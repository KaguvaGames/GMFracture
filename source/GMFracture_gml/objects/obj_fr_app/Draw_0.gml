/// @desc The page's 3D part
draw_clear(DEMO_BACK);
if (page == undefined || !fracture_is_ready() || !jolt_is_ready()) exit;
if (show && array_length(stills) > 0 && !array_contains(stills, frames)) exit; // only some pictures are wanted
if (!autotest || probe > 3 || !variable_struct_exists(page, "speed"))
{
    page.scene();
    exit;
}
// the self-test first times a tiny picture. Where the processor draws (iOS simulator, headless browsers), its pictures stay small
var _t = get_timer();
page.scene();
surface_getpixel(application_surface, 1, 1); // waits until the picture is there
if (++probe > 3)
{
    software = get_timer() - _t > 150000;
    if (software) show_debug_message("GFR: the processor draws here: small pictures");
    surface_resize(application_surface, software ? 320 : DEMO_W, software ? 180 : DEMO_H);
}
