/// @desc The page, and the autotest
if (os_browser != browser_not_a_browser && (page_w != browser_width || page_h != browser_height))
{
    // as large as the page allows
    page_w = browser_width;
    page_h = browser_height;
    var _scale = min(page_w / DEMO_W, page_h / DEMO_H);
    window_set_size(floor(DEMO_W * _scale), floor(DEMO_H * _scale));
    window_center();
}
if (!fracture_is_ready() || !jolt_is_ready()) exit; // browsers: for a moment after the start
if (show)
{
    page.step(1 / 60);
    frames++;
    if (frames > show_seconds * 60) game_end();
    exit;
}
if (autotest && page != undefined && variable_struct_exists(page, "speed") && probe == 0) surface_resize(application_surface, 160, 90);
if (page != undefined)
{
    page.step(min(delta_time / 1000000, 0.1));
    if (autotest && variable_struct_exists(page, "speed") && page.time > 0.5 && probe > 3) array_push(page.speed, delta_time / 1000);
};
if (!autotest)
{
    if (page != undefined && keyboard_check_pressed(vk_escape)) open_page("menu");
    exit;
}

// the autotest: each page for a while, and a picture of it
frames++;
if (turn < 0)
{
    if (frames < 30) exit; // let the window appear
    turn = 0;
    frames = 0;
    open_page(order[0]);
    exit;
}
var _name = order[turn];
var _scene = page != undefined && variable_struct_exists(page, "speed"), _until = _name == "temple" ? 9 : 5;
if ((_name == "tests" && !global.fr_state.done) || (_scene && page.time < _until && current_time - page.opened < 60000)) // simulators without a graphics card are very slow
{
    frames = 0;
    exit;
}
if (frames == 10) shot = _name;
if (frames < (os_browser == browser_not_a_browser ? 13 : 60)) exit; // in a browser the picture is taken from outside, a little later
frames = 0;
if (_scene && array_length(page.speed) > 0)
{
    array_sort(page.speed, true);
    var _n = array_length(page.speed), _info = os_get_info(), _card = "";
    if (_info >= 0)
    {
        _card = _info[? "video_adapter_description"] ?? (_info[? "gl_renderer_string"] ?? "");
        ds_map_destroy(_info);
    }
    fr_log($"  speed: {_name}, {_n} pictures, middle {page.speed[_n div 2]} ms, slowest of 20: {page.speed[floor(_n * 0.95)]} ms, {surface_get_width(application_surface)} x {surface_get_height(application_surface)}, {_card}");
}
turn++;
if (turn < array_length(order))
{
    open_page(order[turn]);
    exit;
}
var _t = global.fr_state;
// the exact number, so that a run that leaves something out is no PASS
var _result = _t.failed == 0 && _t.passed == FR_CHECKS ? "PASS" : "FAIL";
var _text = $"{fracture_get_version()}, on os {os_type}, browser {os_browser}\n";
for (var _i = 0; _i < array_length(_t.lines); _i++) _text += _t.lines[_i] + "\n";
_text += $"{_t.passed} passed, {_t.failed} failed\nRESULT={_result}\n";
show_debug_message($"GFR: {_t.passed} passed, {_t.failed} failed RESULT={_result}");
open_page("menu");
autotest = false;
if (os_browser == browser_not_a_browser)
{
    var _f = file_text_open_write("gmfracture_autotest_log.txt");
    file_text_write_string(_f, _text);
    file_text_close(_f);
    if (os_type == os_android) open_page("temple"); // the emulator's script takes a picture of it
    else if (os_type != os_ios) game_end(); // an iPhone app does not end itself: the log is in the file
}
