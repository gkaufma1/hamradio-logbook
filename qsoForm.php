<?php
// Fields of a contact, for adding (addQso.php) and editing (editForm.php).
// Both set $qso to the values to start with.

$value = function ($field) use ($qso) {
    return e($qso[$field] ?? '');
};

printToken();
?>
<table border="0">
    <tr class="header">
        <th rowspan="2">Date</th>
        <th colspan="2">Time UTC</th>
        <th rowspan="2">Band</th>
        <th rowspan="2">Frequency<br />(Mhz)</th>
        <th rowspan="2">Mode</th>
        <th rowspan="2">Power<br />(W)</th>
        <th rowspan="2">Country/Territory</th>
        <th rowspan="2">Station<br />Called/Worked</th>
        <th rowspan="2">Operator</th>
        <th colspan="2">Report</th>
    </tr>
    <tr class="header">
        <th>Start</th>
        <th>Finish</th>
        <th>Sent</th>
        <th>Rec'd</th>
    </tr>
    <tr class="odd">
        <td><input name="date" type="text" size="10" value="<?php echo $value('d') ?>" /></td>
        <td><input name="timeStart" type="text" size="8" value="<?php echo $value('start') ?>" /></td>
        <td><input name="timeEnd" type="text" size="8" value="<?php echo $value('finish') ?>" /></td>
        <td>
            <select name="band" id="bandSelect" onchange="setFreq(this.value)">
                <?php printOptions(getBands(), $qso['band'] ?? null) ?>
            </select>
        </td>
        <td><input name="freq" type="text" size="6" id="txtFreq" value="<?php echo $value('frequency') ?>" maxlength="10" />MHz</td>
        <td>
            <select name="mode">
                <?php printOptions(getModes(), $qso['mode'] ?? null) ?>
            </select>
        </td>
        <td><input name="power" type="text" size="4" value="<?php echo $value('power') ?>" maxlength="4" /></td>
        <td><input name="location" type="text" id="countryTerritory" value="<?php echo $value('location') ?>" maxlength="30" /></td>
        <td><input name="station" type="text" size="8" value="<?php echo $value('station') ?>" maxlength="8" /></td>
        <td><input name="operator" type="text" value="<?php echo $value('operator') ?>" maxlength="15" /></td>
        <td><input name="rst_rx" type="text" value="<?php echo $value('rst_rx') ?>" maxlength="3" size="3" /></td>
        <td><input name="rst_tx" type="text" value="<?php echo $value('rst_tx') ?>" maxlength="3" size="3" /></td>
    </tr>
</table>
<br />
<table>
    <tr class="header">
        <th colspan="3">QSL</th>
        <th rowspan="2">Remarks</th>
    </tr>
    <tr class="header">
        <th>Sent</th>
        <th>Rec'd</th>
        <th>Info</th>
    </tr>
    <tr class="odd">
        <?php foreach (['qsl_snt', 'qsl_rec'] as $field): ?>
        <td valign="top">
            <select name="<?php echo $field ?>">
                <option value="1"<?php echo empty($qso[$field]) ? '' : ' selected' ?>>Yes</option>
                <option value="0"<?php echo empty($qso[$field]) ? ' selected' : '' ?>>No</option>
            </select>
        </td>
        <?php endforeach ?>
        <td><textarea name="qsl_info" cols="30" rows="5" maxlength="100"><?php echo $value('qsl_info') ?></textarea></td>
        <td><textarea name="remarks" cols="30" rows="5" maxlength="200"><?php echo $value('remarks') ?></textarea></td>
    </tr>
</table>
<br />
