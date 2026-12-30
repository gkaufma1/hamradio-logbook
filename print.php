<?php
// The whole log on a plain page, for printing.

require 'functions.php';
requireLogin();
?>
<html>
<head>
    <link href="style.css" rel="stylesheet" type="text/css" />
    <title><?php echo e($callsign) ?> - Amateur Radio Station Log</title>
</head>
<body>
<p class="screen-only">
    <a href="main.php">Back to the logbook</a>
    <input type="button" value="Print" onclick="window.print()" />
</p>
<h2><b> <?php echo e($callsign) ?> </b> - Amateur Radio Station Log</h2>
<?php
printQsoTable(allQsos());
include 'footer.php';
