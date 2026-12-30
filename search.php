<?php
// Search page: find contacts by callsign and open one for editing.

require 'functions.php';
requireLogin();

$mode = $_GET['mode'] ?? '';

include 'header.php';
include 'menu.html';
?>
<fieldset>
    <legend>Search and Edit</legend>
    <p>Enter a callsign or some part of it to start the search</p>
    <form name="form" action="search.php?mode=search" method="post">
        <input type="text" name="callSignStr" maxlength="8" />
        <input type="submit" name="searchBtn" value="Search" />
    </form>
<?php
if ($mode === 'search') {
    $qsos = searchQsos($_POST['callSignStr'] ?? '');
    if ($qsos) {
        printQsoTable($qsos, true);
    }
} elseif (preg_match('/^edit_(\d+)$/', $mode, $match)) {
    $qso = getQso($match[1]);
    if ($qso) {
        include 'editForm.php';
    }
} elseif ($mode === 'update') {
    // TODO: save the changes made in editForm.php
    echo 'update registro';
}
?>
</fieldset>
<?php
include 'footer.html';
