<?php
// Form to edit one contact. Included by search.php, which sets $qso.
// Not finished: search.php does not save the changes yet.

$showEdit = true;
?>
<form action="search.php?mode=update" method="post">
<table>
    <?php include 'qsoHtmlTableHeader.php' ?>
    <tr class="odd">
        <td><input type="text" name="date" size="8" value="<?php echo e($qso['d']) ?>" /></td>
        <td><input type="text" name="date" size="5" value="<?php echo e($qso['t']) ?>" /></td>
        <td><input type="text" name="date" size="5" value="<?php echo e($qso['t']) ?>" /></td>
        <td>
            <select name="band" id="bandSelect" onchange="setFreq(this.value)">
                <option selected value="<?php echo e($qso['band']) ?>"><?php echo e($qso['band']) ?></option>
                <?php printOptions(getBands()) ?>
            </select>
        </td>
        <td><input name="freq" type="text" size="5" id="txtFreq" value="<?php echo e($qso['frequency']) ?>" maxlength="8" />MHz</td>
        <td>
            <select name="mode">
                <option selected value="<?php echo e($qso['mode']) ?>"><?php echo e($qso['mode']) ?></option>
                <?php printOptions(getModes()) ?>
            </select>
        </td>
        <td><input name="power" type="text" size="3" value="100" maxlength="3" /></td>
        <td><input name="location" type="text" size="10" id="countryTerritory" maxlength="15" value="<?php echo e($qso['location']) ?>" /></td>
        <td><input name="station" type="text" size="8" maxlength="8" value="<?php echo e($qso['station']) ?>" /></td>
        <td><?php echo e($qso['operator']) ?></td>
        <td><?php echo e($qso['rst_rx']) ?></td>
        <td><?php echo e($qso['rst_tx']) ?></td>
        <td><?php echo e($qso['qsl_snt']) ?></td>
        <td><?php echo e($qso['qsl_rec']) ?></td>
        <td class="notes"><?php echo e($qso['qsl_info']) ?></td>
        <td class="notes"><?php echo e($qso['remarks']) ?></td>
        <td><input type="submit" name="submit" value="Update" /></td>
    </tr>
</table>
</form>
