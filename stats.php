<?php
// Statistics page: totals, and the number of contacts by band, mode and year.

require 'functions.php';
requireLogin();

$totals = getTotals();
$tables = [
    'Band' => countQsosBy('band'),
    'Mode' => countQsosBy('mode'),
    'Year' => countQsosBy('YEAR(date_startTime)'),
];

include 'header.php';
include 'menu.html';
?>
<fieldset>
    <legend>Stats</legend>
    <table cellpadding="5">
        <?php foreach ($totals as $label => $count): ?>
        <tr class="odd"><td><?php echo e($label) ?></td><td align="right"><?php echo e($count) ?></td></tr>
        <?php endforeach ?>
    </table>
    <br />
    <?php foreach ($tables as $title => $rows): ?>
    <table cellpadding="5" class="stats">
        <tr class="header"><th><?php echo e($title) ?></th><th>QSOs</th></tr>
        <?php foreach ($rows as $row): ?>
        <tr class="odd"><td><?php echo e($row['name']) ?></td><td align="right"><?php echo e($row['total']) ?></td></tr>
        <?php endforeach ?>
    </table>
    <?php endforeach ?>
</fieldset>
<?php
include 'footer.php';
