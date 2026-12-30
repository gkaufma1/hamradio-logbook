<?php
// Shared code: database access, login check and the contact (QSO) queries.

require_once 'config.php';

// Columns used by every page that lists contacts.
const QSO_COLUMNS = "id, station, operator, location, mode, band, frequency,
    DATE_FORMAT(date_startTime, '%Y-%m-%d') AS d,
    DATE_FORMAT(date_startTime, '%H:%i') AS t,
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
    return fetchRows('SELECT ' . QSO_COLUMNS . ' FROM qso ORDER BY d DESC LIMIT ' . (int) $limit);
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

// Save a contact from the "Add QSO" form.
function addQso(array $form)
{
    runQuery(
        'INSERT INTO qso (station, operator, location, date_startTime, mode, band, frequency,
            rst_rx, rst_tx, qsl_snt, qsl_rec, qsl_info, remarks)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
            strtoupper($form['station']),
            $form['operator'],
            $form['location'],
            $form['date'] . ' ' . $form['timeStart'],
            $form['mode'],
            $form['band'],
            $form['freq'],
            $form['rst_rx'],
            $form['rst_tx'],
            $form['qsl_snt'],
            $form['qsl_rec'],
            $form['qsl_info'],
            $form['remarks'],
        ]
    );
}

// ------------------------------------------------------------------- HTML

// Print the <option> tags of a drop-down list.
function printOptions(array $values)
{
    foreach ($values as $value) {
        echo '<option value="' . e($value) . '">' . e($value) . "</option>\n";
    }
}

// Print the table of contacts, with an edit link on each row if asked for.
function printQsoTable(array $qsos, $showEdit = false)
{
    include 'qsoTable.php';
}
