<?php
// Country names containing ?q=, one per line. Used by js/autocomplete.js.

require 'functions.php';

$q = strtolower($_GET['q'] ?? '');
if (!$q) {
    exit;
}

foreach (fetchColumn('SELECT DISTINCT short_name FROM countries WHERE short_name LIKE ?', ["%$q%"]) as $name) {
    echo "$name\n";
}
