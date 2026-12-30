<?php
// Settings for the logbook. This is the only file you need to edit.

// Station
$callsign = 'CX6CAU';

// Number of contacts listed on the QSO page
$latests_qsos = 10;

// Version shown in the page title
$version = '0.2.0';

// Where visitors can get the source code of this version. The license (AGPL-3.0)
// requires this link, so if you change the code, point it to your own copy.
$source_url = 'https://github.com/gkaufma1/hamradio-logbook/tree/modernize-php';

// Contacts are logged in UTC
date_default_timezone_set('UTC');

// Database
$host_name = 'localhost';
$user_name = 'michel';
$pass_word = 'testpass';
$database_name = 'logbook';
