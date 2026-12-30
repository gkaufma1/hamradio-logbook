<?php
// QSO page: the form to add a contact and the list of latest contacts.

require 'functions.php';
requireLogin();

if (($_GET['mode'] ?? '') === 'add') {
    checkToken();
    addQso($_POST);
    redirect('main.php');
}

include 'header.php';
include 'menu.html';
include 'addQso.php';
include 'qso.php';
include 'footer.php';
