<?php
// Front page: login form and public callsign search.

require 'functions.php';

$searchString = $_POST['searchString'] ?? '';
?>
<html>
<head>
    <link href="style.css" rel="stylesheet" type="text/css" />
    <title><?php echo e($callsign) ?> - Amateur Radio Station Log - Login</title>
</head>
<body>
    <center>
        <h1><?php echo e($callsign) ?></h1>
        <h2>Amateur Radio Station Log</h2>
    </center>
    <form method="post" action="login.php">
        <fieldset>
            <legend>Login</legend>
            <table>
                <tr>
                    <td>Username:</td>
                    <td><input type="text" name="username" size="20" maxlength="20"></td>
                </tr>
                <tr>
                    <td>Password:</td>
                    <td><input type="password" name="password" size="20" maxlength="20"></td>
                </tr>
                <tr>
                    <td colspan="2" align="right"><input type="submit" value="Login"></td>
                </tr>
            </table>
        </fieldset>
    </form>

    <form name="quickSearch" method="post" action="index.php">
        <fieldset>
            <legend>Quick Search</legend>
            Callsign:<input type="text" name="searchString" maxlength="8">
            <input type="submit" value="Search" name="searchBtn">
            <br />
            <?php if ($searchString == ''): ?>
            <div align="center">Enter a callsign to start the search</div>
            <?php elseif (isset($_POST['searchBtn'])): ?>
                <?php $qsos = searchQsos($searchString) ?>
                <?php if ($qsos): ?>
            <table align="center" cellpadding="5">
                <tr class="header">
                    <th>Date/Time (UTC)</th>
                    <th>Station</th>
                    <th>Band</th>
                    <th>Frequency</th>
                    <th>Mode</th>
                    <th>Operator</th>
                    <th>Report</th>
                </tr>
                    <?php foreach ($qsos as $i => $qso): ?>
                <tr bgcolor="<?php echo $i % 2 ? '#C3C3C3' : '#EEEEEE' ?>">
                    <td><?php echo e($qso['d'] . ' ' . $qso['t']) ?></td>
                    <td><?php echo e($qso['station']) ?></td>
                    <td><?php echo e($qso['band']) ?></td>
                    <td><?php echo e($qso['frequency']) ?></td>
                    <td><?php echo e($qso['mode']) ?></td>
                    <td><?php echo e($qso['operator']) ?></td>
                    <td><?php echo e($qso['rst_rx']) ?></td>
                </tr>
                    <?php endforeach ?>
            </table>
                <?php else: ?>
            <div align="center">The search did not find any callsign</div>
                <?php endif ?>
            <?php endif ?>
        </fieldset>
    </form>
<?php
include 'footer.php';
