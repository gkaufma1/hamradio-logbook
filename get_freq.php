<?php
// Default frequency of the band given in ?q=. Used by js/autocomplete.js.

require 'functions.php';

$q = strtolower($_GET['q'] ?? '');
if (!$q) {
    exit;
}

echo implode('', fetchColumn('SELECT frequency FROM bands WHERE band = ?', [$q]));
