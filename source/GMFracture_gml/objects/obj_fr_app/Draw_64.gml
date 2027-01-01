/// @desc Texts and buttons
if (show) exit;
if (page != undefined)
{
    page.draw();
    if (page != undefined)
    {
        demo_text(DEMO_W / 2, 14, page.title, DEMO_TEXT, 30, fa_center);
        if (demo_button(12, 8, 210, 50, "< Back to menu")) open_page("menu");
    }
    exit;
}
demo_text(DEMO_W / 2, 26, "GMFracture", c_white, 64, fa_center);
demo_text(DEMO_W / 2, 124, "Break and cut 3D models while the game runs", DEMO_SOFT, 26, fa_center);
var _cards = [["guardian", "The guardian", "A stone giant, still melted inside.\nBurst it, or cut it in two"], ["window", "The window", "Coloured glass in a dark church:\nthe sun shines through each piece"], ["castle", "The castle", "Each stone is one piece.\nTake the tower's foot away"], ["geode", "The geode", "Crystals inside. Its pieces break\nagain and again"],
    ["vase", "The golden seams", "Cut faces with a material of their\nown: gold"], ["temple", "The temple", "Marble columns and iron balls. What\nnothing holds any more falls"], ["sword", "The sword", "Draw a line, and the fruit under it is\ncut. Or throw it into the air"], ["tests", "Self-test", "Every function, wrong input,\ndamaged files"]];
var _go = "";
for (var _i = 0; _i < 8; _i++)
{
    var _x = 110 + (_i mod 2) * 540, _y = 170 + (_i div 2) * 118, _over = demo_mouse_in(_x, _y, 520, 106);
    demo_round(_x, _y, 520, 106, _over ? #2c3a55 : DEMO_PANEL, 24);
    demo_round(_x, _y + 20, 8, 66, _i == 7 ? DEMO_COOL : DEMO_HOT, 6);
    demo_text(_x + 28, _y + 5, _cards[_i][1], c_white, 30);
    demo_text(_x + 28, _y + 44, _cards[_i][2], DEMO_SOFT, 20);
    if (_over && mouse_check_button_pressed(mb_left) && !autotest) _go = _cards[_i][0];
}
var _ready = fracture_is_ready() && jolt_is_ready();
demo_text(DEMO_W / 2, 650, _ready ? $"{fracture_get_version()}. The physics is GMJolt" : "One moment...", DEMO_SOFT, 20, fa_center);
if (_go != "" && _ready) open_page(_go);
