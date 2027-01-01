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
// A film: GMFRACTURE_SHOW=temple, sword, throw, burst, cut, window, castle, geode or vase. 60 pictures for each second in the folder fracture_show.
// GMFRACTURE_SECONDS: how long. GMFRACTURE_STILLS="1,2.5": only the pictures at these seconds
show_name = _desktop ? environment_get_variable("GMFRACTURE_SHOW") : "";
show = show_name != "";
show_seconds = 10;
stills = [];
if (show)
{
    if (environment_get_variable("GMFRACTURE_SECONDS") != "") show_seconds = real(environment_get_variable("GMFRACTURE_SECONDS"));
    var _list = environment_get_variable("GMFRACTURE_STILLS");
    if (_list != "") stills = string_split(_list, ",");
    for (var _i = 0; _i < array_length(stills); _i++) stills[_i] = round(real(stills[_i]) * 60);
    if (array_length(stills) > 0) show_seconds = stills[array_length(stills) - 1] / 60;
    film_small = -1;
}
autotest = DEMO_AUTOTEST || (_desktop && environment_get_variable("GMFRACTURE_AUTOTEST") != "");
for (var _i = 0; _i <= parameter_count(); _i++)
{
    if (string_pos("autotest", parameter_string(_i)) > 0) autotest = true;
}
order = ["tests", "temple", "sword", "guardian", "window", "castle", "geode", "vase", "menu"];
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
        case "sword": page = new DemoSwordPage(show, show && show_name == "throw"); break;
        case "guardian": page = new DemoGuardianPage(show ? show_name : ""); break;
        case "window": page = new DemoWindowPage(show ? show_name : ""); break;
        case "castle": page = new DemoCastlePage(show ? show_name : ""); break;
        case "geode": page = new DemoStudioPage("geode", show ? show_name : ""); break;
        case "vase": page = new DemoStudioPage("vase", show ? show_name : ""); break;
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
// the guardian's model: browsers need a moment for it
guardian_file = -1;
guardian_load = -1;
if (_desktop) guardian_file = buffer_load("guardian.bin");
else
{
    guardian_load = buffer_create(1, buffer_grow, 1);
    guardian_id = buffer_load_async(guardian_load, "guardian.bin", 0, -1);
}
if (show)
{
    // twice as large as the film, for smooth edges
    surface_resize(application_surface, 3840, 2160);
    var _page = show_name;
    switch (show_name)
    {
        case "burst":
        case "cut": _page = "guardian"; break;
        case "throw": _page = "sword"; break;
    }
    open_page(_page);
}
else if (!autotest) open_page("menu");
