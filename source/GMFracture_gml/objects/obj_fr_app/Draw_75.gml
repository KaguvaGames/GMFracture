/// @desc The autotest's pictures. In a browser the test tool takes them: it waits for this line
if (show)
{
    if (frames == 0 || (array_length(stills) > 0 && !array_contains(stills, frames))) exit;
    if (!surface_exists(film_small)) film_small = surface_create(1920, 1080);
    surface_set_target(film_small);
    draw_clear_alpha(c_black, 1);
    gpu_set_blendenable(false);
    gpu_set_texfilter(true);
    gpu_set_colorwriteenable(true, true, true, false);
    draw_surface_stretched(application_surface, 0, 0, 1920, 1080);
    gpu_set_colorwriteenable(true, true, true, true);
    gpu_set_texfilter(false);
    gpu_set_blendenable(true);
    surface_reset_target();
    surface_save(film_small, $"fracture_show/{show_name}_" + string_replace_all(string_format(frames, 4, 0), " ", "0") + ".png");
    exit;
}
if (shot == "") exit;
show_debug_message($"GFR: shot {shot} .");
if (os_browser == browser_not_a_browser) screen_save(game_save_id + $"gmfracture_autotest_{shot}.png");
shot = "";
