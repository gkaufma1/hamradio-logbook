<?php
// Check the username and password sent by the form on index.php.

require 'functions.php';

$username = $_POST['username'] ?? '';
$password = $_POST['password'] ?? '';

if (empty($username) || empty($password)) {
    redirect('index.php');
}

$users = fetchRows(
    'SELECT user_id FROM users WHERE username = ? AND password = ?',
    [$username, md5($password)]
);
if (!$users) {
    redirect('index.php');
}

session_start();
$_SESSION['username'] = $username;
redirect('main.php');
