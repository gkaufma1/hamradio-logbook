// Suggest country names while typing in the Country/Territory box.
$(function() {
    $("#countryTerritory").autocomplete("get_country_list.php", {
        width: 260,
        matchContains: true,
        selectFirst: false
    });
});

// Fill in the frequency when a band is chosen.
function setFreq(band) {
    $.get("get_freq.php", { q: band }, function(frequency) {
        $("#txtFreq").val(frequency);
    });
}
