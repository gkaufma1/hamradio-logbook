<?php // Table of contacts. Included by printQsoTable(), which sets $qsos and $showEdit. ?>
<table border="0">
    <?php include 'qsoHtmlTableHeader.php' ?>
    <?php foreach ($qsos as $i => $qso): ?>
    <tr class="<?php echo $i % 2 ? 'odd' : 'even' ?>">
        <td><?php echo e($qso['d']) ?></td>
        <td><?php echo e($qso['t']) ?></td>
        <td><?php echo e($qso['t_end']) ?></td>
        <td><?php echo e($qso['band']) ?></td>
        <td><?php echo e($qso['frequency']) ?></td>
        <td><?php echo e($qso['mode']) ?></td>
        <td><?php echo e($qso['power']) ?></td>
        <td><?php echo e($qso['location']) ?></td>
        <td><?php echo e($qso['station']) ?></td>
        <td><?php echo e($qso['operator']) ?></td>
        <td><?php echo e($qso['rst_rx']) ?></td>
        <td><?php echo e($qso['rst_tx']) ?></td>
        <td><?php echo e($qso['qsl_snt']) ?></td>
        <td><?php echo e($qso['qsl_rec']) ?></td>
        <td class="notes"><?php echo e($qso['qsl_info']) ?></td>
        <td class="notes"><?php echo e($qso['remarks']) ?></td>
        <?php if ($showEdit): ?>
        <td><a href="search.php?mode=edit_<?php echo e($qso['id']) ?>"><center><img src="img/Modify.png" /></center></a></td>
        <?php endif ?>
    </tr>
    <?php endforeach ?>
</table>
