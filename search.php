<?php
// Search page: find contacts by callsign, and change or delete them.

require 'functions.php';
requireLogin();

$mode = $_GET['mode'] ?? '';

if ($mode === 'update') {
    checkToken();
    updateQso($_POST['id'], $_POST);
    redirect('search.php?mode=updated');
}
if ($mode === 'delete') {
    checkToken();
    deleteQso($_POST['id']);
    redirect('search.php?mode=deleted');
}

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
    } else {
        echo '<p>The search did not find any callsign</p>';
    }
} elseif (preg_match('/^edit_(\d+)$/', $mode, $match)) {
    $qso = getQso($match[1]);
    if ($qso) {
        include 'editForm.php';
    } else {
        echo '<p>That contact does not exist</p>';
    }
} elseif ($mode === 'updated') {
    echo '<p>The changes were saved</p>';
} elseif ($mode === 'deleted') {
    echo '<p>The contact was deleted</p>';
}
?>
</fieldset>
<?php
include 'footer.php';
