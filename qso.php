<?php // List of the latest contacts. Included by main.php. ?>
<fieldset>
    <legend>Latest <?php echo e($latests_qsos) ?> QSOs</legend>
    <?php printQsoTable(latestQsos($latests_qsos)) ?>
</fieldset>
