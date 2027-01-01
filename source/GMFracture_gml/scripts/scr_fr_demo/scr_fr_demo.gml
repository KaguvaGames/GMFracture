// The demo's buttons and texts, and the 3D view. The pages are in scr_fr_temple, scr_fr_sword and scr_fr_pages, the autotest in scr_fr_tests.

#macro DEMO_W 1280
#macro DEMO_H 720
#macro DEMO_AUTOTEST false // the Android and iOS scripts turn it on: there are no environment variables
#macro Autotest:DEMO_AUTOTEST true // the configuration Autotest does too
#macro DEMO_BACK #12161f
#macro DEMO_PANEL #1b2230
#macro DEMO_LINE #2d3850
#macro DEMO_TEXT #e8eef8
#macro DEMO_SOFT #8b9ab5
#macro DEMO_HOT #ffb454
#macro DEMO_COOL #5cc8ff
#macro DEMO_GOOD #7bdc9a
#macro DEMO_BAD #ff7a7a

/// @param {Real} _size height of the letters' line in pixels
function demo_text(_x, _y, _text, _color = DEMO_TEXT, _size = 24, _align = fa_left)
{
    draw_set_font(fnt_fr);
    draw_set_halign(_align);
    var _s = _size / 32;
    draw_text_transformed_color(_x, _y, _text, _s, _s, 0, _color, _color, _color, _color, 1);
    draw_set_halign(fa_left);
}
function demo_round(_x, _y, _w, _h, _color, _r = 12)
{
    draw_roundrect_color_ext(_x, _y, _x + _w - 1, _y + _h - 1, _r, _r, _color, _color, false);
}
function demo_dot(_x, _y, _r, _color) { draw_circle_color(_x, _y, _r, _color, _color, false); }
function demo_mouse_in(_x, _y, _w, _h)
{
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x, _y, _x + _w, _y + _h);
}
/// A button: true when it was clicked or touched just now
function demo_button(_x, _y, _w, _h, _text, _lit = false, _size = 24)
{
    var _over = demo_mouse_in(_x, _y, _w, _h);
    demo_round(_x, _y, _w, _h, _lit ? #2c6e93 : (_over ? #35435f : #27324a));
    demo_text(_x + _w / 2, _y + _h / 2 - _size * 0.68, _text, _lit ? c_white : DEMO_TEXT, _size, fa_center);
    return _over && mouse_check_button_pressed(mb_left) && !obj_fr_app.autotest;
}
/// A slider. Returns the value it has now
function demo_slider(_key, _x, _y, _w, _name, _value, _low, _high, _digits = 2)
{
    static _held = "";
    if (!mouse_check_button(mb_left)) _held = "";
    if (mouse_check_button_pressed(mb_left) && demo_mouse_in(_x - 10, _y, _w + 20, 56) && !obj_fr_app.autotest) _held = _key;
    if (_held == _key) _value = lerp(_low, _high, clamp((device_mouse_x_to_gui(0) - _x) / _w, 0, 1));
    var _at = _x + _w * clamp((_value - _low) / (_high - _low), 0, 1);
    demo_text(_x, _y, _name, DEMO_SOFT, 20);
    demo_text(_x + _w, _y, string_format(_value, 1, _digits), DEMO_TEXT, 20, fa_right);
    demo_round(_x, _y + 36, _w, 8, DEMO_LINE, 6);
    demo_round(_x, _y + 36, max(8, _at - _x), 8, DEMO_COOL, 6);
    demo_dot(_at, _y + 40, 11, c_white);
    return _value;
}
/// 23,358
function demo_count(_n)
{
    var _t = string_format(_n, 1, 0), _out = "";
    while (string_length(_t) > 3)
    {
        _out = "," + string_copy(_t, string_length(_t) - 2, 3) + _out;
        _t = string_copy(_t, 1, string_length(_t) - 3);
    }
    return _t + _out;
}
/// 12.3 KB
function demo_bytes(_n)
{
    if (_n < 1000) return $"{round(_n)} bytes";
    if (_n < 1000000) return string_format(_n / 1000, 1, 1) + " KB";
    return string_format(_n / 1000000, 1, 2) + " MB";
}

// ------------------------------------------------------------------------------------------------------------------- the 3D view of both scenes

/// Phones and browsers get smaller shadow maps
/// Windows with a graphics part built into the processor
function demo_intel()
{
    static _is = undefined;
    if (_is != undefined) return _is;
    var _info = os_get_info();
    _is = _info >= 0 && string_pos("Intel", string(_info[? "video_adapter_description"] ?? "")) > 0;
    if (_info >= 0) ds_map_destroy(_info);
    return _is;
}
function demo_small() { return os_browser != browser_not_a_browser || os_type == os_android || os_type == os_ios; }

enum Look { Marble, Clay, Melon, Orange, Coconut, Iron, Ground, Wood, Sky }

/// Camera, sun, shadows, dust and shd_fr_show. draw_all(): what the scene draws, in the shadow maps too
function DemoStage(_shadow_radius) constructor
{
    eye = [0, -10, 5];
    to = [0, 0, 0];
    fov = 42;
    camera = camera_create();
    shadow = new JoltShadow(demo_small() || demo_intel() ? 2048 : 4096);
    above = new JoltShadow(1024);
    radius = _shadow_radius;
    sun = [0.62, 0.52, -0.58];
    single = buffer_create(64, buffer_fixed, 4);
    puffs = [];
    dust_format = undefined;
    dust = vertex_create_buffer();
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    dust_format = vertex_format_end();
    u = {};
    var _names = ["u_matrices", "u_pieces", "u_last", "u_sun", "u_light", "u_texel", "u_eye", "u_above"];
    u_depth = {};
    for (var _i = 0; _i < array_length(_names); _i++)
    {
        u[$ _names[_i]] = shader_get_uniform(shd_fr_show, _names[_i]);
        u_depth[$ _names[_i]] = shader_get_uniform(shd_fr_depth, _names[_i]);
    }
    depths = false; // the shadow maps are being drawn
    map_sun = shader_get_sampler_index(shd_fr_show, "u_map");
    map_above = shader_get_sampler_index(shd_fr_show, "u_map2");
    var _m = fracture_model_create_box(2, 2, 2);
    box = fracture_model_to_vbuff(_m);
    fracture_model_destroy(_m);

    /// from the eye through a place of the picture (0 to 1)
    static ray = function(_px, _py)
    {
        var _f = [to[0] - eye[0], to[1] - eye[1], to[2] - eye[2]], _l = point_distance_3d(0, 0, 0, _f[0], _f[1], _f[2]);
        _f = [_f[0] / _l, _f[1] / _l, _f[2] / _l];
        var _h = point_distance(0, 0, _f[0], _f[1]), _r = [_f[1] / _h, -_f[0] / _h, 0];
        var _up = [_r[1] * _f[2], -_r[0] * _f[2], _r[0] * _f[1] - _r[1] * _f[0]];
        var _t = dtan(fov / 2), _x = (_px * 2 - 1) * _t * DEMO_W / DEMO_H, _y = (1 - _py * 2) * _t;
        var _d = [_f[0] + _r[0] * _x + _up[0] * _y, _f[1] + _r[1] * _x + _up[1] * _y, _f[2] + _r[2] * _x + _up[2] * _y];
        _l = point_distance_3d(0, 0, 0, _d[0], _d[1], _d[2]);
        return [_d[0] / _l, _d[1] / _l, _d[2] / _l];
    };
    /// where a place of the world is in the picture (0 to 1), and how far away
    static project = function(_x, _y, _z)
    {
        var _p = matrix_transform_vertex(matrix_build_lookat(eye[0], eye[1], eye[2], to[0], to[1], to[2], 0, 0, 1), _x, _y, _z), _t = dtan(fov / 2) * _p[2], _r = ray(1, 0.5), _m = ray(0.5, 0.5);
        var _side = (_x - eye[0]) * (_r[0] - _m[0]) + (_y - eye[1]) * (_r[1] - _m[1]) > (_m[0] * (_x - eye[0]) + _m[1] * (_y - eye[1]) + _m[2] * (_z - eye[2])) * (_m[0] * (_r[0] - _m[0]) + _m[1] * (_r[1] - _m[1])) ? 1 : -1;
        return [0.5 + abs(_p[0]) * _side / _t / 2 * DEMO_H / DEMO_W, 0.5 - _p[1] / _t / 2, _p[2]];
    };

    static uniforms = function(_pass)
    {
        depths = _pass > 0;
        shader_set(depths ? shd_fr_depth : shd_fr_show);
        shader_set_uniform_f_array(depths ? u_depth.u_light : u.u_light, _pass == 2 ? above.matrix : shadow.matrix);
        if (depths) return;
        var _l = point_distance_3d(0, 0, 0, sun[0], sun[1], sun[2]);
        shader_set_uniform_f(u.u_sun, sun[0] / _l, sun[1] / _l, sun[2] / _l);
        shader_set_uniform_f_array(u.u_above, above.matrix);
        shader_set_uniform_f(u.u_texel, 1 / shadow.size);
        shader_set_uniform_f(u.u_eye, eye[0], eye[1], eye[2]);
        texture_set_stage(map_sun, surface_get_texture(shadow.map));
        texture_set_stage(map_above, surface_get_texture(above.map));
        gpu_set_texfilter_ext(map_sun, false);
        gpu_set_texfilter_ext(map_above, false);
        gpu_set_texrepeat_ext(map_sun, false);
        gpu_set_texrepeat_ext(map_above, false);
    };
    /// all pieces of a FractureMesh(models, 32). places: 16 f32 for each, looks: 4 f32 for each
    static draw_mesh = function(_mesh, _places, _looks)
    {
        var _u = depths ? u_depth : u;
        shader_set_uniform_f(_u.u_last, 31);
        for (var _i = 0; _i < _mesh.pieces; _i += 32)
        {
            var _n = min(32, _mesh.pieces - _i);
            shader_set_uniform_f_buffer(_u.u_matrices, _places, _i * 64, _n * 16);
            if (!depths) shader_set_uniform_f_buffer(_u.u_pieces, _looks, _i * 16, _n * 4);
            _mesh.draw_group(_i, _n);
        }
    };
    /// one model, with its own matrix
    static draw_one = function(_vbuff, _matrix, _look, _x = 0, _y = 0, _z = 0)
    {
        var _u = depths ? u_depth : u;
        shader_set_uniform_f(_u.u_last, 0);
        shader_set_uniform_f_array(_u.u_matrices, _matrix);
        if (!depths) shader_set_uniform_f(_u.u_pieces, _x, _y, _z, _look);
        vertex_submit(_vbuff, pr_trianglelist, -1);
    };

    static puff = function(_x, _y, _z, _size, _vx, _vy, _vz, _color = #e9dcc6)
    {
        if (array_length(puffs) < 220) array_push(puffs, [_x, _y, _z, _vx, _vy, _vz, 0, random_range(1.1, 2.6), _size * random_range(0.6, 1.2), merge_color(_color, #c9b49a, random(1))]);
    };
    static step_dust = function(_dt)
    {
        for (var _i = array_length(puffs) - 1; _i >= 0; _i--)
        {
            var _p = puffs[_i], _slow = exp(-_dt * 2.6);
            _p[6] += _dt;
            if (_p[6] >= _p[7])
            {
                array_delete(puffs, _i, 1);
                continue;
            }
            for (var _k = 0; _k < 3; _k++)
            {
                _p[_k] += _p[_k + 3] * _dt;
                _p[_k + 3] *= _slow;
            }
            _p[2] = max(0.1, _p[2]);
        }
    };
    static draw_dust = function()
    {
        var _n = array_length(puffs);
        if (_n == 0) return;
        for (var _i = 0; _i < _n; _i++)
        {
            var _p = puffs[_i];
            _p[10] = point_distance_3d(_p[0], _p[1], _p[2], eye[0], eye[1], eye[2]);
        }
        array_sort(puffs, function(_a, _b) { return _b[10] - _a[10]; });
        var _m = ray(0.5, 0.5), _h = point_distance(0, 0, _m[0], _m[1]), _r = [_m[1] / _h, -_m[0] / _h], _up = [_r[1] * _m[2], -_r[0] * _m[2], _r[0] * _m[1] - _r[1] * _m[0]];
        static _corner = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
        vertex_begin(dust, dust_format);
        for (var _i = 0; _i < _n; _i++)
        {
            var _p = puffs[_i], _t = _p[6] / _p[7], _s = _p[8] * (0.35 + 1.4 * sqrt(_t)), _a = 0.42 * (1 - _t) * min(1, _t * 12);
            for (var _k = 0; _k < 12; _k += 2)
            {
                var _x = (_corner[_k] * 2 - 1) * _s, _y = (1 - _corner[_k + 1] * 2) * _s;
                vertex_position_3d(dust, _p[0] + _r[0] * _x + _up[0] * _y, _p[1] + _r[1] * _x + _up[1] * _y, _p[2] + _up[2] * _y);
                vertex_colour(dust, _p[9], _a);
                vertex_texcoord(dust, _corner[_k], _corner[_k + 1]);
            }
        }
        vertex_end(dust);
        shader_set(shd_fr_dust);
        gpu_set_blendenable(true);
        gpu_set_zwriteenable(false);
        vertex_submit(dust, pr_trianglelist, -1);
        gpu_set_zwriteenable(true);
        shader_reset();
    };

    static draw = function(_draw_all, _x, _y, _z)
    {
        shadow.start(_x, _y, _z, radius, sun[0], sun[1], sun[2]);
        uniforms(1);
        _draw_all();
        shader_reset();
        shadow.finish();
        above.start(_x, _y, _z, radius, 0, 0, -1);
        uniforms(2);
        _draw_all();
        shader_reset();
        above.finish();
        gpu_set_blendenable(false);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_cullmode(cull_noculling);
        camera_set_view_mat(camera, matrix_build_lookat(eye[0], eye[1], eye[2], to[0], to[1], to[2], 0, 0, 1));
        camera_set_proj_mat(camera, matrix_build_projection_perspective_fov(-fov, -DEMO_W / DEMO_H, 0.1, 900));
        camera_apply(camera);
        matrix_set(matrix_world, matrix_build_identity());
        uniforms(0);
        draw_one(box, matrix_build(eye[0], eye[1], eye[2], 0, 0, 0, 300, 300, 300), Look.Sky);
        _draw_all();
        shader_reset();
        draw_dust();
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
    };
    static destroy = function()
    {
        shadow.destroy();
        above.destroy();
        camera_destroy(camera);
        vertex_delete_buffer(dust);
        vertex_format_delete(dust_format);
        vertex_delete_buffer(box);
        buffer_delete(single);
    };
}

/// A physics shape for a piece, around its centre of gravity
function demo_hull(_model, _center, _most = 24, _scale = 1)
{
    static _b = buffer_create(256 * 12, buffer_fixed, 4);
    var _n = fracture_model_write_hull(_model, _most, _center[0], _center[1], _center[2], _b, 0);
    if (_n < 4) return -1;
    if (_scale != 1) for (var _i = 0; _i < _n * 12; _i += 4) buffer_poke(_b, _i, buffer_f32, buffer_peek(_b, _i, buffer_f32) * _scale);
    return jolt_shape_create_hull(_b, 0, 12, _n);
}

/// The dark strip under the texts of a scene
function demo_strip()
{
    draw_set_alpha(0.55);
    draw_rectangle_color(0, 638, DEMO_W, DEMO_H, #14100c, #14100c, #14100c, #14100c, false);
    draw_rectangle_color(0, 0, DEMO_W, 66, #14100c, #14100c, #14100c, #14100c, false);
    draw_set_alpha(1);
}
/// GMJolt's { x, y, z } as [x, y, z]
function demo_array(_v) { return [_v.x, _v.y, _v.z]; }
