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
var _cards = [["temple", "The temple", "Marble columns, an urn, and iron balls. What nothing\nholds any more falls"], ["sword", "The sword", "Draw a line, and everything under it is cut.\nThe insides are really there"], ["tests", "Self-test", "Every function, wrong input, damaged files"]];
var _go = "";
for (var _i = 0; _i < 3; _i++)
{
    var _x = 240, _y = 190 + _i * 150, _over = demo_mouse_in(_x, _y, 800, 136);
    demo_round(_x, _y, 800, 136, _over ? #2c3a55 : DEMO_PANEL, 24);
    demo_round(_x, _y + 26, 8, 84, _i == 2 ? DEMO_COOL : DEMO_HOT, 6);
    demo_text(_x + 34, _y + 8, _cards[_i][1], c_white, 38);
    demo_text(_x + 34, _y + 58, _cards[_i][2], DEMO_SOFT, 24);
    if (_over && mouse_check_button_pressed(mb_left) && !autotest) _go = _cards[_i][0];
}
var _ready = fracture_is_ready() && jolt_is_ready();
demo_text(DEMO_W / 2, 650, _ready ? $"{fracture_get_version()}. The physics is GMJolt" : "One moment...", DEMO_SOFT, 20, fa_center);
if (_go != "" && _ready) open_page(_go);
