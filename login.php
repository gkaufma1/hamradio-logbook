<?php
// Check the username and password sent by the form on index.php.

require 'functions.php';

$username = $_POST['username'] ?? '';
$password = $_POST['password'] ?? '';

if (empty($username) || empty($password) || !checkPassword($username, $password)) {
    redirect('index.php');
}

session_start();
session_regenerate_id(true);
$_SESSION['username'] = $username;
redirect('main.php');
