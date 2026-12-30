<?php
// Form to add a contact. Included by main.php.

$qso = [
    'd' => date('Y-m-d'),
    'start' => date('H:i:s'),
    'finish' => date('H:i:s'),
    'frequency' => '430.000',
    'power' => '100',
];
?>
<fieldset>
    <legend>QSO</legend>
    <form action="main.php?mode=add" method="post">
        <?php include 'qsoForm.php' ?>
        <input type="submit" name="submit" value="Add QSO" />
    </form>
</fieldset>
