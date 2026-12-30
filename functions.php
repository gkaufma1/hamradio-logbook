<?php
// Shared code: database access, login check and the contact (QSO) queries.

require_once 'config.php';

// Columns used by every page that lists contacts.
const QSO_COLUMNS = "id, station, operator, location, mode, band, frequency, power,
    DATE_FORMAT(date_startTime, '%Y-%m-%d') AS d,
    DATE_FORMAT(date_startTime, '%H:%i') AS t,
    DATE_FORMAT(date_endTime, '%H:%i') AS t_end,
    TIME(date_startTime) AS start, TIME(date_endTime) AS finish,
    rst_rx, rst_tx, qsl_snt, qsl_rec, qsl_info, remarks";

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

// Show database errors as a plain message instead of a blank page.
set_exception_handler(function ($error) {
    echo 'Error: ' . e($error->getMessage());
});

$dbh = new mysqli($host_name, $user_name, $pass_word, $database_name);

// ---------------------------------------------------------------- helpers

// Escape a value for use in HTML. ISO-8859-1 makes this leave accented
// characters untouched, whichever character set the database uses.
function e($value)
{
    return htmlspecialchars((string) $value, ENT_QUOTES, 'ISO-8859-1');
}

function redirect($page)
{
    header("Location: $page");
    exit;
}

// Send visitors who are not logged in back to the login page.
function requireLogin()
{
    session_start();
    if (!isset($_SESSION['username'])) {
        redirect('index.php');
    }
}

// --------------------------------------------------------------- database

// Run a query. Values go in $params, one for each ? in the SQL.
function runQuery($sql, array $params = [])
{
    global $dbh;
    $statement = $dbh->prepare($sql);
    if ($params) {
        $statement->bind_param(str_repeat('s', count($params)), ...$params);
    }
    $statement->execute();
    return $statement->get_result();
}

function fetchRows($sql, array $params = [])
{
    return runQuery($sql, $params)->fetch_all(MYSQLI_ASSOC);
}

// Return the first column of each row. An error is reported as a PHP warning
// and gives an empty list, so a missing lookup table does not stop the page.
function fetchColumn($sql, array $params = [])
{
    try {
        return array_column(runQuery($sql, $params)->fetch_all(MYSQLI_NUM), 0);
    } catch (mysqli_sql_exception $error) {
        trigger_error($error->getMessage(), E_USER_WARNING);
        return [];
    }
}

// --------------------------------------------------------------- contacts

function getBands()
{
    return fetchColumn('SELECT band FROM bands ORDER BY CAST(frequency AS DECIMAL) DESC');
}

function getModes()
{
    return fetchColumn('SELECT mode FROM modes');
}

function latestQsos($limit)
{
    return fetchRows('SELECT ' . QSO_COLUMNS . ' FROM qso ORDER BY date_startTime DESC, id DESC LIMIT ' . (int) $limit);
}

// The whole log, oldest contact first.
function allQsos()
{
    return fetchRows('SELECT ' . QSO_COLUMNS . ' FROM qso ORDER BY date_startTime, id');
}

function searchQsos($callsign)
{
    return fetchRows(
        'SELECT ' . QSO_COLUMNS . ' FROM qso WHERE station LIKE ? ORDER BY date_startTime DESC',
        ["%$callsign%"]
    );
}

// Return one contact, or null if there is none with that id.
function getQso($id)
{
    return fetchRows('SELECT ' . QSO_COLUMNS . ' FROM qso WHERE id = ?', [$id])[0] ?? null;
}

// Turn the fields of the contact form into database values, by column.
function qsoValues(array $form)
{
    $start = $form['date'] . ' ' . $form['timeStart'];
    $end = null;
    if (trim($form['timeEnd']) !== '') {
        $end = $form['date'] . ' ' . $form['timeEnd'];
        // A contact that finishes "before" it starts ran past midnight.
        if (strtotime($end) < strtotime($start)) {
            $end = date('Y-m-d H:i:s', strtotime("$end +1 day"));
        }
    }
    return [
        'station' => strtoupper($form['station']),
        'operator' => $form['operator'],
        'location' => $form['location'],
        'date_startTime' => $start,
        'date_endTime' => $end,
        'mode' => $form['mode'],
        'band' => $form['band'],
        'frequency' => $form['freq'],
        'power' => $form['power'],
        'rst_rx' => $form['rst_rx'],
        'rst_tx' => $form['rst_tx'],
        'qsl_snt' => $form['qsl_snt'],
        'qsl_rec' => $form['qsl_rec'],
        'qsl_info' => $form['qsl_info'],
        'remarks' => $form['remarks'],
    ];
}

function addQso(array $form)
{
    $values = qsoValues($form);
    $columns = implode(', ', array_keys($values));
    $marks = implode(', ', array_fill(0, count($values), '?'));
    runQuery("INSERT INTO qso ($columns) VALUES ($marks)", array_values($values));
}

function updateQso($id, array $form)
{
    $values = qsoValues($form);
    $columns = implode(' = ?, ', array_keys($values)) . ' = ?';
    runQuery("UPDATE qso SET $columns WHERE id = ?", array_merge(array_values($values), [$id]));
}

function deleteQso($id)
{
    runQuery('DELETE FROM qso WHERE id = ?', [$id]);
}

// ------------------------------------------------------------- statistics

function getTotals()
{
    return fetchRows("SELECT COUNT(*) AS 'Contacts',
        COUNT(DISTINCT station) AS 'Different stations',
        COUNT(DISTINCT NULLIF(location, '')) AS 'Countries/territories',
        COALESCE(SUM(qsl_snt), 0) AS 'QSL cards sent',
        COALESCE(SUM(qsl_rec), 0) AS 'QSL cards received'
        FROM qso")[0];
}

// Count contacts by a column or SQL expression. Never pass it user input.
function countQsosBy($expression)
{
    return fetchRows("SELECT $expression AS name, COUNT(*) AS total FROM qso
        GROUP BY name ORDER BY total DESC, name");
}

// ------------------------------------------------------------------ login

function checkPassword($username, $password)
{
    $user = fetchRows('SELECT user_id, password FROM users WHERE username = ?', [$username])[0] ?? null;
    if (!$user) {
        return false;
    }
    if (password_verify($password, $user['password'])) {
        return true;
    }
    // Older databases hold an MD5 hash. Replace it with a strong one, but only
    // if the column has room for it (see install/upgrade.sql).
    if (!hash_equals($user['password'], md5($password))) {
        return false;
    }
    $size = fetchColumn("SELECT CHARACTER_MAXIMUM_LENGTH FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'password'")[0] ?? 0;
    if ($size >= 255) {
        runQuery('UPDATE users SET password = ? WHERE user_id = ?',
            [password_hash($password, PASSWORD_DEFAULT), $user['user_id']]);
    }
    return true;
}

// Forms that change the log carry a token from the session, so that another
// website can't send them in the user's name.
function printToken()
{
    if (empty($_SESSION['token'])) {
        $_SESSION['token'] = bin2hex(random_bytes(16));
    }
    echo '<input type="hidden" name="token" value="' . e($_SESSION['token']) . '" />';
}

function checkToken()
{
    if (!hash_equals($_SESSION['token'] ?? '', $_POST['token'] ?? '') || empty($_POST['token'])) {
        redirect('main.php');
    }
}

// ------------------------------------------------------------------- HTML

// Print the <option> tags of a drop-down list. $selected is kept as a choice
// even if it is not in the list.
function printOptions(array $values, $selected = null)
{
    if ($selected !== null && !in_array($selected, $values, true)) {
        array_unshift($values, $selected);
    }
    foreach ($values as $value) {
        $mark = $value === $selected ? ' selected' : '';
        echo '<option value="' . e($value) . "\"$mark>" . e($value) . "</option>\n";
    }
}

// Print the table of contacts, with an edit link on each row if asked for.
function printQsoTable(array $qsos, $showEdit = false)
{
    include 'qsoTable.php';
}
