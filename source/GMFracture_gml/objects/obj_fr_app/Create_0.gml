/// The demo's controller: the menu, one page at a time, and the autotest
page = undefined;
page_w = 0;
page_h = 0;
draw_set_circle_precision(24);
display_set_gui_size(DEMO_W, DEMO_H);
if (os_browser == browser_not_a_browser && os_type != os_android && os_type != os_ios) window_set_size(DEMO_W, DEMO_H);

// Unattended run: GMFRACTURE_AUTOTEST=1, the argument -autotest, or ?autotest=1 in a browser. Tests, then pictures of every
// page, then the log file, and the game ends.
var _desktop = os_browser == browser_not_a_browser;
show = _desktop && environment_get_variable("GMFRACTURE_SHOW") != ""; // a film: 1 the temple, 2 the sword. 30 pictures for each second in the folder show
autotest = DEMO_AUTOTEST || (_desktop && environment_get_variable("GMFRACTURE_AUTOTEST") != "");
for (var _i = 0; _i <= parameter_count(); _i++)
{
    if (string_pos("autotest", parameter_string(_i)) > 0) autotest = true;
}
order = ["tests", "temple", "sword", "menu"];
turn = -1;
frames = 0;
shot = "";
probe = 0;
software = false;

open_page = function(_name)
{
    if (page != undefined) page.clean();
    page = undefined;
    switch (_name)
    {
        case "temple": page = new DemoTemplePage(show); break;
        case "sword": page = new DemoSwordPage(show); break;
        case "tests": page = new DemoTestsPage(); break;
    }
};

if (autotest) exception_unhandled_handler(function(_e)
{
    show_debug_message($"GFR: exception {_e.longMessage}");
    if (os_browser == browser_not_a_browser)
    {
        var _f = file_text_open_write("gmfracture_autotest_log.txt");
        if (variable_global_exists("fr_state")) for (var _i = 0; _i < array_length(global.fr_state.lines); _i++) file_text_write_string(_f, global.fr_state.lines[_i] + "\n");
        file_text_write_string(_f, $"{_e.longMessage}\nRESULT=FAIL\n");
        file_text_close(_f);
    }
    return 1;
});
if (show)
{
    surface_resize(application_surface, 1920, 1080);
    open_page(environment_get_variable("GMFRACTURE_SHOW") == "2" ? "sword" : "temple");
}
else if (!autotest) open_page("menu");
