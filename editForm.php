<?php // Forms to change or delete one contact. Included by search.php, which sets $qso. ?>
<form action="search.php?mode=update" method="post">
    <input type="hidden" name="id" value="<?php echo e($qso['id']) ?>" />
    <?php include 'qsoForm.php' ?>
    <input type="submit" name="submit" value="Update" />
</form>
<form action="search.php?mode=delete" method="post" onsubmit="return confirm('Delete this contact?')">
    <?php printToken() ?>
    <input type="hidden" name="id" value="<?php echo e($qso['id']) ?>" />
    <input type="submit" name="submit" value="Delete" />
</form>
