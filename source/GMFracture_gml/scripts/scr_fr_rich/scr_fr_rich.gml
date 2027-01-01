// The richer view of the later scenes (evening, day, studio, church), and DemoRuins: things that stand until something hits them

enum Rich { Sky = 8, Guardian = 20, Geode = 21, Tower = 22, Wall = 23, Roof = 24, Porcelain = 25, Gold = 26, Plaza = 27, Grass = 28, Studio = 29, Iron = 30, Tree = 31, Church = 40, Floor = 41, Bench = 42, Ball = 43, Candle = 44 }
enum Mood { Evening, Day, Studio, Church }

/// The handles of a shader's uniforms, by name
function demo_handles(_shader)
{
    static _names = ["u_matrices", "u_pieces", "u_last", "u_sun", "u_suncolor", "u_low", "u_high", "u_light", "u_texel", "u_eye", "u_above", "u_mood", "u_lamp", "u_lampcolor", "u_way", "u_mode"];
    var _u = {};
    for (var _i = 0; _i < array_length(_names); _i++) _u[$ _names[_i]] = shader_get_uniform(_shader, _names[_i]);
    _u.map = shader_get_sampler_index(_shader, "u_map");
    _u.map2 = shader_get_sampler_index(_shader, "u_map2");
    _u.noise = shader_get_sampler_index(_shader, "u_noise");
    _u.map3 = shader_get_sampler_index(_shader, "u_map3");
    return _u;
}

/// Camera, light, shadows, dust, sparks and glow. draw_all(): the scene's solid things. draw_glass(): see-through things, or undefined
function DemoRichStage(_shadow_radius, _mood) : DemoStage(_shadow_radius) constructor
{
    mood = _mood;
    time = 0;
    heat = 0;
    glass_left = 1;
    fog = 0.006;
    lamp = [0, 0, 0, 0];
    lamp_color = [1, 0.42, 0.10];
    glow = [1, 0.35]; // of what glows, of what is white
    sparks = [];
    tint = undefined;
    pass = 0;
    u = demo_handles(mood == Mood.Church ? shd_fr_nave : shd_fr_rich);
    solid_u = u;
    glass_u = demo_handles(shd_fr_glass);
    glow_step = shader_get_uniform(shd_fr_glow, "u_step");
    glow_pick = shader_get_uniform(shd_fr_glow, "u_pick");
    near_ = -1; // the surfaces of the glow
    near2 = -1;
    wide = -1;
    wide2 = -1;
    dust_tone = c_white;
    switch (mood)
    {
        case Mood.Evening:
            sun = [0.84, 0.34, -0.36];
            sun_color = [2.9, 1.32, 0.50];
            low = [0.16, 0.075, 0.060];
            high = [0.10, 0.13, 0.27];
            fog = 0.008;
            dust_tone = #a88070;
            break;
        case Mood.Day:
            sun = [0.66, 0.50, -0.55];
            sun_color = [2.7, 2.15, 1.50];
            low = [0.15, 0.16, 0.09];
            high = [0.30, 0.42, 0.62];
            fog = 0.0045;
            break;
        case Mood.Studio:
            sun = [0.60, 0.42, -0.68];
            sun_color = [2.5, 2.2, 1.9];
            low = [0.05, 0.055, 0.08];
            high = [0.20, 0.23, 0.32];
            dust_tone = #8890a0;
            break;
        case Mood.Church:
            sun = [0.17, -0.82, -0.47];
            sun_color = [9.5, 8.0, 6.2];
            low = [0, 0, 0];
            high = [0, 0, 0];
            tint = new JoltShadow(demo_small() ? 1024 : 2048);
            dust_tone = #90a0c0;
            break;
    }

    static uniforms = function(_pass)
    {
        depths = _pass > 0;
        pass = _pass;
        u = solid_u;
        if (depths)
        {
            shader_set(shd_fr_depth);
            shader_set_uniform_f_array(u_depth.u_light, _pass == 2 ? above.matrix : shadow.matrix);
            return;
        }
        shader_set(mood == Mood.Church ? shd_fr_nave : shd_fr_rich);
        shared();
        shader_set_uniform_f(u.u_mood, mood == Mood.Church ? 0 : mood, time, mood == Mood.Church ? glass_left : heat, mood == Mood.Church ? 0.0105 : fog);
        if (mood == Mood.Church)
        {
            shader_set_uniform_f_array(u.u_way, shadow.matrix);
            texture_set_stage(u.map3, surface_get_texture(tint.map));
            gpu_set_texfilter_ext(u.map3, true);
            gpu_set_texrepeat_ext(u.map3, false);
            return;
        }
        shader_set_uniform_f_array(u.u_low, low);
        shader_set_uniform_f_array(u.u_high, high);
        shader_set_uniform_f_array(u.u_lamp, lamp);
        shader_set_uniform_f_array(u.u_lampcolor, lamp_color);
        shader_set_uniform_f_array(u.u_above, above.matrix);
        texture_set_stage(u.map2, surface_get_texture(above.map));
        gpu_set_texfilter_ext(u.map2, false);
        gpu_set_texrepeat_ext(u.map2, false);
    };
    /// what both the solid things and the glass need
    static shared = function()
    {
        var _l = point_distance_3d(0, 0, 0, sun[0], sun[1], sun[2]);
        shader_set_uniform_f_array(u.u_light, shadow.matrix);
        shader_set_uniform_f(u.u_sun, sun[0] / _l, sun[1] / _l, sun[2] / _l);
        shader_set_uniform_f_array(u.u_suncolor, sun_color);
        shader_set_uniform_f(u.u_eye, eye[0], eye[1], eye[2]);
        shader_set_uniform_f(u.u_texel, 1 / shadow.size);
        if (u.noise != -1)
        {
            texture_set_stage(u.noise, surface_get_texture(demo_noise()));
            gpu_set_texfilter_ext(u.noise, true);
            gpu_set_texrepeat_ext(u.noise, true);
        }
        texture_set_stage(u.map, surface_get_texture(shadow.map));
        gpu_set_texfilter_ext(u.map, false);
        gpu_set_texrepeat_ext(u.map, false);
    };
    static glass_pass = function(_draw_glass, _mode)
    {
        u = glass_u;
        depths = false;
        shader_set(shd_fr_glass);
        shared();
        shader_set_uniform_f(u.u_mode, _mode);
        _draw_glass();
        shader_reset();
        u = solid_u;
    };

    static puff = function(_x, _y, _z, _size, _vx, _vy, _vz, _color = #e9dcc6)
    {
        if (array_length(puffs) < 260) array_push(puffs, [_x, _y, _z, _vx, _vy, _vz, 0, random_range(1.3, 3.2), _size * random_range(0.6, 1.3), demo_times(merge_color(_color, #c9b49a, random(0.6)), dust_tone), 0]);
    };
    static spark = function(_x, _y, _z, _vx, _vy, _vz, _size = 0.05, _life = 1.5, _color = #ff9a3c)
    {
        if (array_length(sparks) < 500) array_push(sparks, [_x, _y, _z, _vx, _vy, _vz, 0, _life * random_range(0.5, 1.3), _size * random_range(0.6, 1.4), _color]);
    };
    static step_sparks = function(_dt)
    {
        var _slow = exp(-_dt * 0.9), _keep = 0, _n = array_length(sparks);
        for (var _i = 0; _i < _n; _i++)
        {
            var _p = sparks[_i];
            _p[6] += _dt;
            if (_p[6] >= _p[7]) continue;
            _p[0] += _p[3] * _dt;
            _p[1] += _p[4] * _dt;
            _p[2] += _p[5] * _dt;
            _p[3] *= _slow;
            _p[4] *= _slow;
            _p[5] = _p[5] * _slow - 5.5 * _dt;
            if (_p[2] < 0.03)
            {
                _p[2] = 0.03;
                _p[5] = abs(_p[5]) * 0.35;
            }
            sparks[_keep] = _p;
            _keep++;
        }
        array_resize(sparks, _keep);
    };
    static draw_sparks = function()
    {
        var _n = array_length(sparks);
        if (_n == 0) return;
        static _corner = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
        vertex_begin(dust, dust_format);
        for (var _i = 0; _i < _n; _i++)
        {
            var _p = sparks[_i], _ex = _p[0] - eye[0], _ey = _p[1] - eye[1], _ez = _p[2] - eye[2];
            var _l = max(0.01, point_distance_3d(0, 0, 0, _p[3], _p[4], _p[5])), _lx = _p[3] / _l, _ly = _p[4] / _l, _lz = _p[5] / _l; // along its way
            var _sx = _ly * _ez - _lz * _ey, _sy = _lz * _ex - _lx * _ez, _sz = _lx * _ey - _ly * _ex, _sl = max(0.001, point_distance_3d(0, 0, 0, _sx, _sy, _sz));
            var _s = _p[8], _long = _s + min(1.2, _l * 0.022), _a = min(1, (1 - _p[6] / _p[7]) * 2.5);
            for (var _k = 0; _k < 12; _k += 2)
            {
                var _x = (_corner[_k] * 2 - 1) * _s / _sl, _y = (_corner[_k + 1] * 2 - 1) * _long;
                vertex_position_3d(dust, _p[0] + _sx * _x + _lx * _y, _p[1] + _sy * _x + _ly * _y, _p[2] + _sz * _x + _lz * _y);
                vertex_colour(dust, _p[9], _a);
                vertex_texcoord(dust, _corner[_k], _corner[_k + 1]);
            }
        }
        vertex_end(dust);
        shader_set(shd_fr_dust);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_one, bm_one, bm_one);
        gpu_set_zwriteenable(false);
        vertex_submit(dust, pr_trianglelist, -1);
        gpu_set_zwriteenable(true);
        gpu_set_blendmode(bm_normal);
        shader_reset();
    };

    /// 2D on the whole picture, and back
    static flat = function(_w, _h)
    {
        before = [matrix_get(matrix_view), matrix_get(matrix_projection)];
        matrix_set(matrix_world, matrix_build_identity());
        matrix_set(matrix_view, matrix_build_lookat(_w / 2, _h / 2, -100, _w / 2, _h / 2, 0, 0, 1, 0));
        matrix_set(matrix_projection, matrix_build_projection_ortho(_w, _h, 1, 200));
    };
    static solid_again = function()
    {
        matrix_set(matrix_view, before[0]);
        matrix_set(matrix_projection, before[1]);
    };
    static soften = function(_from, _to, _dx, _dy, _pick, _white)
    {
        surface_set_target(_to);
        draw_clear_alpha(c_black, 1);
        shader_set(shd_fr_glow);
        shader_set_uniform_f(glow_step, _dx, _dy);
        shader_set_uniform_f(glow_pick, _pick, _white);
        draw_surface_stretched(_from, 0, 0, surface_get_width(_to), surface_get_height(_to));
        shader_reset();
        surface_reset_target();
    };
    static shine = function()
    {
        var _screen = application_surface, _w = surface_get_width(_screen), _h = surface_get_height(_screen), _w1 = 480, _h1 = 270, _w2 = 120, _h2 = 68;
        if (!surface_exists(near_)) near_ = surface_create(_w1, _h1);
        if (!surface_exists(near2)) near2 = surface_create(_w1, _h1);
        if (!surface_exists(wide)) wide = surface_create(_w2, _h2);
        if (!surface_exists(wide2)) wide2 = surface_create(_w2, _h2);
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(false);
        gpu_set_texfilter(true);
        gpu_set_texrepeat(false);
        soften(_screen, near_, 0.25 / _w1, 0.25 / _h1, glow[0], glow[1]);
        soften(near_, wide, 1 / _w1, 1 / _h1, 0, 0);
        soften(near_, near2, 1 / _w1, 0, 0, 0);
        soften(near2, near_, 0, 1 / _h1, 0, 0);
        soften(wide, wide2, 1.3 / _w2, 0, 0, 0);
        soften(wide2, wide, 0, 1.3 / _h2, 0, 0);
        flat(_w, _h);
        gpu_set_blendenable(true);
        gpu_set_blendmode(bm_add);
        gpu_set_colorwriteenable(true, true, true, false);
        draw_surface_ext(near_, 0, 0, _w / _w1, _h / _h1, 0, c_white, 0.55);
        draw_surface_ext(wide, 0, 0, _w / _w2, _h / _h2, 0, c_white, 0.75);
        gpu_set_blendmode(bm_normal);
        // the picture's corners a little darker
        var _c = c_black, _d = _w * 0.34;
        draw_primitive_begin(pr_trianglelist);
        for (var _i = 0; _i < 4; _i++)
        {
            var _x = _i mod 2 == 0 ? 0 : _w, _y = _i < 2 ? 0 : _h;
            draw_vertex_color(_x, _y, c_black, 0.42);
            draw_vertex_color(_x + (_x == 0 ? _d : -_d), _y, c_black, 0);
            draw_vertex_color(_x, _y + (_y == 0 ? _d : -_d), c_black, 0);
        }
        draw_primitive_end();
        gpu_set_blendenable(false);
        gpu_set_colorwriteenable(false, false, false, true);
        draw_set_alpha(1);
        draw_rectangle_color(-2, -2, _w + 2, _h + 2, _c, _c, _c, _c, false);
        gpu_set_colorwriteenable(true, true, true, true);
        gpu_set_texfilter(false);
        solid_again();
        gpu_set_blendenable(true);
    };

    static draw = function(_draw_all, _x, _y, _z, _draw_glass = undefined)
    {
        gpu_set_blendmode(bm_normal);
        demo_noise();
        shadow.start(_x, _y, _z, radius, sun[0], sun[1], sun[2]);
        uniforms(1);
        _draw_all();
        shader_reset();
        shadow.finish();
        if (mood != Mood.Church)
        {
            above.start(_x, _y, _z, radius, 0, 0, -1);
            uniforms(2);
            _draw_all();
            shader_reset();
            above.finish();
        }
        else if (_draw_glass != undefined)
        {
            tint.start(_x, _y, _z, radius, sun[0], sun[1], sun[2]);
            gpu_set_blendenable(true);
            gpu_set_blendmode_ext(bm_dest_colour, bm_zero);
            gpu_set_ztestenable(false);
            glass_pass(_draw_glass, 2);
            gpu_set_blendmode(bm_normal);
            tint.finish();
        }
        gpu_set_blendenable(false);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_cullmode(cull_noculling);
        camera_set_view_mat(camera, matrix_build_lookat(eye[0], eye[1], eye[2], to[0], to[1], to[2], 0, 0, 1));
        camera_set_proj_mat(camera, matrix_build_projection_perspective_fov(-fov, -DEMO_W / DEMO_H, 0.1, 900));
        camera_apply(camera);
        matrix_set(matrix_world, matrix_build_identity());
        uniforms(0);
        draw_one(box, matrix_build(eye[0], eye[1], eye[2], 0, 0, 0, 300, 300, 300), Rich.Sky);
        _draw_all();
        shader_reset();
        if (_draw_glass != undefined)
        {
            gpu_set_blendenable(true);
            gpu_set_zwriteenable(false);
            gpu_set_blendmode_ext(bm_dest_colour, bm_zero);
            gpu_set_colorwriteenable(true, true, true, false);
            glass_pass(_draw_glass, 0);
            gpu_set_blendmode_ext(bm_one, bm_one);
            gpu_set_colorwriteenable(true, true, true, true);
            glass_pass(_draw_glass, 1);
            gpu_set_blendmode(bm_normal);
            gpu_set_zwriteenable(true);
        }
        gpu_set_colorwriteenable(true, true, true, false); // dust does not glow
        draw_dust();
        gpu_set_colorwriteenable(true, true, true, true);
        draw_sparks();
        shine();
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
    };
    static destroy = function()
    {
        shadow.destroy();
        above.destroy();
        if (tint != undefined) tint.destroy();
        var _s = [near_, near2, wide, wide2];
        for (var _i = 0; _i < 4; _i++) if (surface_exists(_s[_i])) surface_free(_s[_i]);
        camera_destroy(camera);
        vertex_delete_buffer(dust);
        vertex_format_delete(dust_format);
        vertex_delete_buffer(box);
        buffer_delete(single);
    };
}
/// Chance numbers as a picture, for the shaders' noise
function demo_noise()
{
    static _s = -1, _b = -1;
    if (surface_exists(_s)) return _s;
    if (_b == -1)
    {
        var _old = random_get_seed(), _one = array_create(65536);
        random_set_seed(77);
        for (var _i = 0; _i < 65536; _i++) _one[_i] = irandom(255);
        random_set_seed(_old);
        _b = buffer_create(262144, buffer_fixed, 1);
        for (var _y = 0; _y < 256; _y++) for (var _x = 0; _x < 256; _x++) buffer_write(_b, buffer_u32, $ff000000 | _one[_y * 256 + _x] | (_one[((_y + 17) & 255) * 256 + ((_x + 37) & 255)] << 8));
    }
    _s = surface_create(256, 256);
    buffer_set_surface(_b, _s, 0);
    return _s;
}
function demo_times(_a, _b)
{
    return make_color_rgb(color_get_red(_a) * color_get_red(_b) / 255, color_get_green(_a) * color_get_green(_b) / 255, color_get_blue(_a) * color_get_blue(_b) / 255);
}
/// A ball's outline for fracture_model_create_lathe
function demo_ball_outline(_radius, _n)
{
    var _outline = [];
    for (var _i = 0; _i <= _n; _i++) array_push(_outline, _i == 0 || _i == _n ? 0 : dsin(_i * 180 / _n) * _radius, -dcos(_i * 180 / _n) * _radius);
    return _outline;
}
function demo_vbuff(_model)
{
    var _v = fracture_model_to_vbuff(_model);
    fracture_model_destroy(_model);
    return _v;
}

/// Things that are broken before they are hit, and stand on what FractureLinks says still holds them. The temple does the same by itself.
/// _pieces, _chunks, _balls: the most of each
function DemoRuins(_stage, _pieces, _chunks, _balls, _ball_radius, _density = 7000) constructor
{
    stage = _stage;
    most = _pieces;
    most_chunks = _chunks;
    most_balls = _balls;
    places = buffer_create((most + most_chunks + most_balls) * 64, buffer_fixed, 4);
    looks = buffer_create(most * 16, buffer_fixed, 4);
    spare = buffer_create(64, buffer_fixed, 4);
    world = jolt_world_create_def({ gravity_z: -9.81, max_bodies: 4096, max_contacts: 30000 });
    var _ground = jolt_body_create(world, jolt_shape_create_box(400, 400, 2, -1), JoltBody.Static, 0, 0, -1, 0, 0, 0);
    jolt_body_set(_ground, JoltBodyParam.Friction, 0.8);
    models = [];
    objects = [];
    chunks = array_create(most_chunks, undefined);
    balls = [];
    next_ball = 0;
    updates = 0;
    split_age = 0.15;     // a falling part may break after this many seconds
    split_jump = 2.2;     // when its speed changes by this much
    dust_color = #e9dcc6;
    dust_size = 1;
    strength = 1;         // how wide a ball breaks
    on_hit = undefined;   // function(object, x, y, z, speed)
    wake = 0;
    mesh = undefined;
    var _shape = jolt_shape_create_sphere(_ball_radius);
    jolt_shape_set(_shape, JoltShapeParam.Density, _density);
    for (var _i = 0; _i < most_balls; _i++)
    {
        var _b = jolt_body_create_def(world, { shape: _shape, z: -60, slot: most + most_chunks + _i, bullet: true, friction: 0.5, bounce: 0.2 });
        jolt_body_set(_b, JoltBodyParam.Enabled, 0);
        array_push(balls, _b);
    }
    ball_radius = _ball_radius;
    ball_mesh = demo_vbuff(fracture_model_create_lathe(demo_ball_outline(_ball_radius, 20), 36));
    ball_look = stage.mood == Mood.Church ? Rich.Ball : Rich.Iron;

    /// The pieces of one break; they are destroyed in ready(). _o: { kind, density, x, y, z: where its 0, 0, 0 stands, whole: a vertex buffer that is drawn
    /// until the first hit, or -1, least: FractureLinks }. Returns its number. Then set its links' anchors.
    /// loose: how large a piece is for the physics. Under 1, stones of a wall don't jam each other
    /// back: how many of the pieces that come loose fly back towards where the ball came from, 0 to 1
    static add = function(_models, _o)
    {
        _o.first = array_length(models);
        _o.count = array_length(_models);
        _o.links = new FractureLinks(_models, _o[$ "least"] ?? 0.003);
        _o.whole = _o[$ "whole"] ?? -1;
        _o.x = _o[$ "x"] ?? 0;
        _o.y = _o[$ "y"] ?? 0;
        _o.z = _o[$ "z"] ?? 0;
        _o.density = _o[$ "density"] ?? 2300;
        _o.hidden = array_create(_o.count, false);
        _o.reach = 0;
        for (var _i = 0; _i < _o.count; _i++)
        {
            var _c = _o.links.centers[_i];
            _o.reach = max(_o.reach, point_distance(0, 0, _c[0], _c[1]));
            _c[0] += _o.x;
            _c[1] += _o.y;
            _c[2] += _o.z;
        }
        models = array_concat(models, _models);
        array_push(objects, _o);
        return array_length(objects) - 1;
    };
    /// A piece that is not there from the start: the gaps of a battlement
    static leave_out = function(_o, _piece)
    {
        _o.hidden[_piece] = true;
        _o.links.held[_piece] = false;
    };
    static ready = function()
    {
        mesh = new FractureMesh(models, 32);
        var _n = mesh.pieces;
        shapes = array_create(_n, -1);
        body = array_create(_n, -1);
        homes = array_create(_n);
        buffer_fill(places, 0, buffer_f32, 0, buffer_get_size(places));
        for (var _i = 0; _i < array_length(objects); _i++)
        {
            var _o = objects[_i];
            for (var _k = 0; _k < _o.count; _k++)
            {
                var _p = _o.first + _k, _c = mesh.centers[_p];
                homes[_p] = [_c[0] + _o.x, _c[1] + _o.y, _c[2] + _o.z];
                buffer_poke(looks, _p * 16, buffer_f32, _c[0]);
                buffer_poke(looks, _p * 16 + 4, buffer_f32, _c[1]);
                buffer_poke(looks, _p * 16 + 8, buffer_f32, _c[2]);
                buffer_poke(looks, _p * 16 + 12, buffer_f32, _o.kind);
                if (_o.hidden[_k]) continue;
                shapes[_p] = demo_hull(models[_p], _c, 24, _o[$ "loose"] ?? 1);
                if (shapes[_p] <= 0) continue;
                jolt_shape_set(shapes[_p], JoltShapeParam.Density, _o.density);
                var _h = homes[_p];
                body[_p] = jolt_body_create_def(world, { shape: shapes[_p], type: JoltBody.Static, x: _h[0], y: _h[1], z: _h[2], slot: _p, friction: 0.7 });
            }
            if (_o.whole == -1) place_pieces(_o);
        }
        fracture_models_destroy(models);
        models = [];
        jolt_world_optimize(world);
    };
    static place = function(_p, _x, _y, _z)
    {
        buffer_poke(places, _p * 64, buffer_f32, 1);
        buffer_poke(places, _p * 64 + 20, buffer_f32, 1);
        buffer_poke(places, _p * 64 + 40, buffer_f32, 1);
        buffer_poke(places, _p * 64 + 60, buffer_f32, 1);
        buffer_poke(places, _p * 64 + 48, buffer_f32, _x);
        buffer_poke(places, _p * 64 + 52, buffer_f32, _y);
        buffer_poke(places, _p * 64 + 56, buffer_f32, _z);
    };
    static place_pieces = function(_o)
    {
        for (var _k = 0; _k < _o.count; _k++)
        {
            var _h = homes[_o.first + _k];
            if (!_o.hidden[_k]) place(_o.first + _k, _h[0], _h[1], _h[2]);
        }
    };
    static show_pieces = function(_o)
    {
        if (_o.whole == -1) return;
        vertex_delete_buffer(_o.whole);
        _o.whole = -1;
        place_pieces(_o);
    };
    static throw_ball = function(_x, _y, _z, _to_x, _to_y, _to_z, _speed)
    {
        var _b = balls[next_ball], _l = point_distance_3d(_x, _y, _z, _to_x, _to_y, _to_z);
        next_ball = (next_ball + 1) mod most_balls;
        jolt_body_set(_b, JoltBodyParam.Enabled, 1);
        jolt_body_set_position(_b, _x, _y, _z);
        jolt_body_set_velocity(_b, (_to_x - _x) / _l * _speed, (_to_y - _y) / _l * _speed, (_to_z - _z) / _l * _speed + 9.81 * _l / _speed / 2);
        return _b;
    };
    static let_go = function(_p, _vx, _vy, _vz, _turn = 90)
    {
        if (body[_p] <= 0) return;
        jolt_body_destroy(body[_p]);
        var _h = homes[_p];
        body[_p] = jolt_body_create_def(world, { shape: shapes[_p], x: _h[0], y: _h[1], z: _h[2], slot: _p, friction: 0.7, bounce: 0.05 });
        jolt_body_set_velocity(body[_p], _vx, _vy, _vz);
        jolt_body_set_turn(body[_p], random_range(-_turn, _turn), random_range(-_turn, _turn), random_range(-_turn, _turn));
    };
    /// Pieces that fall together are one body until it hits something. _list: numbers in the whole mesh
    static make_chunk = function(_o, _list, _v = [0, 0, 0], _turn = undefined)
    {
        var _free = 0;
        while (_free < most_chunks && chunks[_free] != undefined) _free++;
        if (_free >= most_chunks || array_length(_list) < 2)
        {
            for (var _i = 0; _i < array_length(_list); _i++) let_go(_list[_i], _v[0], _v[1], _v[2], 20);
            return undefined;
        }
        var _x = 0, _y = 0, _z = 0, _w = 0;
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _p = _list[_i], _m = mesh.volumes[_p], _h = homes[_p];
            _x += _h[0] * _m;
            _y += _h[1] * _m;
            _z += _h[2] * _m;
            _w += _m;
        }
        _x /= _w;
        _y /= _w;
        _z /= _w;
        var _shape = jolt_shape_create_compound(), _in = [];
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _p = _list[_i], _h = homes[_p];
            if (body[_p] <= 0) continue;
            jolt_body_destroy(body[_p]);
            body[_p] = -1;
            jolt_shape_compound_add(_shape, shapes[_p], _h[0] - _x, _h[1] - _y, _h[2] - _z, 0, 0, 0, _i);
            array_push(_in, [_p, _h[0] - _x, _h[1] - _y, _h[2] - _z]);
        }
        var _b = jolt_body_create_def(world, { shape: _shape, x: _x, y: _y, z: _z, slot: most + _free, friction: 0.7 });
        jolt_body_set_velocity(_b, _v[0], _v[1], _v[2]);
        if (_turn == undefined) jolt_body_set_turn(_b, random_range(-14, 14), random_range(-14, 14), 0);
        else jolt_body_set_turn(_b, _turn[0], _turn[1], _turn[2]);
        chunks[_free] = { body: _b, list: _in, shape: _shape, v: [0, 0, 0], age: 0, size: _w, object: _o, made: updates, jump: split_jump, wait: split_age };
        return chunks[_free];
    };
    static split_chunk = function(_i)
    {
        var _k = chunks[_i], _t = jolt_body_get_transform(_k.body), _every = max(1, array_length(_k.list) div 26);
        for (var _n = 0; _n < array_length(_k.list); _n++)
        {
            var _l = _k.list[_n], _p = _l[0], _at = demo_array(jolt_body_to_world(_k.body, _l[1], _l[2], _l[3])), _v = demo_array(jolt_body_get_point_velocity(_k.body, _at[0], _at[1], _at[2]));
            body[_p] = jolt_body_create_def(world, { shape: shapes[_p], x: _at[0], y: _at[1], z: _at[2], rx: _t.rx, ry: _t.ry, rz: _t.rz, slot: _p, friction: 0.7, bounce: 0.05 });
            jolt_body_set_velocity(body[_p], _v[0] * 0.85 + random_range(-0.6, 0.6), _v[1] * 0.85 + random_range(-0.6, 0.6), _v[2] * 0.7 + random(0.8));
            if (_n mod _every == 0) stage.puff(_at[0], _at[1], _at[2], 1.1 * dust_size, random_range(-2, 2), random_range(-2, 2), random_range(0, 1.5), dust_color);
        }
        jolt_body_destroy(_k.body);
        jolt_shape_destroy(_k.shape);
        chunks[_i] = undefined;
    };
    static damage = function(_x, _y, _z, _radius, _vx, _vy, _vz, _not = undefined, _push = 3)
    {
        var _any = false;
        for (var _i = 0; _i < array_length(objects); _i++)
        {
            var _o = objects[_i];
            if (_o == _not || point_distance(_x, _y, _o.x, _o.y) > _o.reach + _radius + 1) continue;
            var _hit = _o.links.hit(_x, _y, _z, _radius), _n = array_length(_hit.loose);
            if (_n == 0) continue;
            _any = true;
            show_pieces(_o);
            for (var _k = 0; _k < _n; _k++)
            {
                var _c = _o.links.centers[_hit.loose[_k]], _s = (random(1) < (_o[$ "back"] ?? 0) ? -0.26 : 0.34) * random_range(0.5, 1.2);
                let_go(_o.first + _hit.loose[_k], _vx * _s + (_c[0] - _x) * _push, _vy * _s + (_c[1] - _y) * _push, _vz * _s + (_c[2] - _z) * _push + 1);
                if (dust_size > 0) repeat (2) stage.puff(_c[0], _c[1], _c[2], 0.9 * dust_size, _vx * 0.12 + random_range(-2, 2), _vy * 0.12 + random_range(-2, 2), random_range(-0.5, 2), dust_color);
            }
            for (var _k = 0; _k < array_length(_hit.groups); _k++) make_chunk(_o, numbers(_o, _hit.groups[_k]));
            if (on_hit != undefined) on_hit(_i, _x, _y, _z);
        }
        return _any;
    };
    /// numbers in the object -> in the whole mesh
    static numbers = function(_o, _group)
    {
        var _list = [];
        for (var _i = 0; _i < array_length(_group); _i++) if (!_o.hidden[_group[_i]]) array_push(_list, _o.first + _group[_i]);
        return _list;
    };
    /// Everything of it with its centre above z that is still held falls as one
    static drop = function(_o, _z = -1000, _v = [0, 0, 0], _turn = undefined)
    {
        var _list = [];
        show_pieces(_o);
        for (var _k = 0; _k < _o.count; _k++)
        {
            if (!_o.links.held[_k] || _o.links.centers[_k][2] < _z) continue;
            _o.links.held[_k] = false;
            array_push(_list, _o.first + _k);
        }
        return array_length(_list) > 0 ? make_chunk(_o, _list, _v, _turn) : undefined;
    };

    static step = function(_dt)
    {
        // a ball breaks what it is about to touch, so that it goes through
        var _hits = false;
        for (var _i = 0; _i < most_balls; _i++)
        {
            if (!jolt_body_get(balls[_i], JoltBodyParam.Enabled)) continue;
            var _v = demo_array(jolt_body_get_velocity(balls[_i])), _l = point_distance_3d(0, 0, 0, _v[0], _v[1], _v[2]);
            if (_l < 7) continue;
            var _t = jolt_body_get_transform(balls[_i]), _steps = ceil(_l * _dt / 0.5);
            for (var _k = 1; _k <= _steps; _k++)
            {
                var _f = _dt * 1.3 * _k / _steps;
                if (damage(_t.x + _v[0] * _f, _t.y + _v[1] * _f, _t.z + _v[2] * _f, (ball_radius * 1.36 + _l * 0.016) * strength, _v[0], _v[1], _v[2]))
                {
                    _hits = true;
                    jolt_body_set_velocity(balls[_i], _v[0] * 0.86, _v[1] * 0.86, _v[2] * 0.86);
                    break;
                }
            }
        }
        updates++;
        jolt_world_update(world, _dt);
        jolt_world_write_matrices(world, places, 0, 0, false);
        for (var _i = 0; _i < most_chunks; _i++)
        {
            var _k = chunks[_i];
            if (_k == undefined || _k.made == updates) continue;
            _k.age += _dt;
            var _v = demo_array(jolt_body_get_velocity(_k.body)), _jump = point_distance_3d(_v[0], _v[1], _v[2] + 9.81 * _dt, _k.v[0], _k.v[1], _k.v[2]);
            if ((_k.age > _k.wait && _jump > _k.jump) || (_k.age > 1 + _k.wait && !jolt_body_get(_k.body, JoltBodyParam.Awake)))
            {
                var _t = jolt_body_get_transform(_k.body), _strong = _jump > 4 && _k.size > 0.8, _o = _k.object;
                split_chunk(_i);
                if (_strong) damage(_t.x, _t.y, _t.z, 1.0, _k.v[0], _k.v[1], _k.v[2], _o);
                continue;
            }
            _k.v = _v;
            var _m = jolt_matrix(places, most + _i);
            for (var _n = 0; _n < 12; _n++) buffer_poke(spare, _n * 4, buffer_f32, _m[_n]);
            for (var _n = 0; _n < array_length(_k.list); _n++)
            {
                var _l = _k.list[_n], _at = _l[0] * 64;
                buffer_copy(spare, 0, 48, places, _at);
                buffer_poke(places, _at + 48, buffer_f32, _m[12] + _m[0] * _l[1] + _m[4] * _l[2] + _m[8] * _l[3]);
                buffer_poke(places, _at + 52, buffer_f32, _m[13] + _m[1] * _l[1] + _m[5] * _l[2] + _m[9] * _l[3]);
                buffer_poke(places, _at + 56, buffer_f32, _m[14] + _m[2] * _l[1] + _m[6] * _l[2] + _m[10] * _l[3]);
                buffer_poke(places, _at + 60, buffer_f32, 1);
            }
        }
        return _hits;
    };
    static draw_balls = function()
    {
        for (var _i = 0; _i < most_balls; _i++) if (jolt_body_get(balls[_i], JoltBodyParam.Enabled)) stage.draw_one(ball_mesh, jolt_matrix(places, most + most_chunks + _i), ball_look);
    };
    static draw = function()
    {
        for (var _i = 0; _i < array_length(objects); _i++)
        {
            var _o = objects[_i];
            if (_o.whole != -1) stage.draw_one(_o.whole, matrix_build(_o.x, _o.y, _o.z, 0, 0, 0, 1, 1, 1), _o.kind);
        }
        stage.draw_mesh(mesh, places, looks);
    };
    static destroy = function()
    {
        if (mesh != undefined) mesh.destroy();
        for (var _i = 0; _i < array_length(objects); _i++) if (objects[_i].whole != -1) vertex_delete_buffer(objects[_i].whole);
        vertex_delete_buffer(ball_mesh);
        jolt_destroy_all();
        buffer_delete(places);
        buffer_delete(looks);
        buffer_delete(spare);
    };
}

/// The mouse's ray, and the keys for the camera of the later scenes. _c: { yaw, high, far } is changed
function demo_around(_c, _dt, _low, _top)
{
    if (keyboard_check(vk_left) || keyboard_check(ord("A"))) _c.yaw -= _dt * 50;
    if (keyboard_check(vk_right) || keyboard_check(ord("D"))) _c.yaw += _dt * 50;
    if (keyboard_check(vk_up) || keyboard_check(ord("W"))) _c.high = min(_top, _c.high + _dt * 7);
    if (keyboard_check(vk_down) || keyboard_check(ord("S"))) _c.high = max(_low, _c.high - _dt * 7);
}
function demo_clicked() { return mouse_check_button_pressed(mb_left) && device_mouse_y_to_gui(0) > 64 && !obj_fr_app.autotest; }

/// Many models in one vertex buffer; they are destroyed
function demo_merge(_models)
{
    var _size = 0, _at = 0;
    for (var _i = 0; _i < array_length(_models); _i++) _size += fracture_model_get_size(_models[_i], FracturePart.All);
    var _b = buffer_create(_size, buffer_fixed, 1);
    for (var _i = 0; _i < array_length(_models); _i++)
    {
        fracture_model_write(_models[_i], FracturePart.All, 0, 0, 0, _b, _at);
        _at += fracture_model_get_size(_models[_i], FracturePart.All);
    }
    fracture_models_destroy(_models);
    buffer_set_used_size(_b, _size);
    var _v = vertex_create_buffer_from_buffer_ext(_b, fracture_vertex_format(), 0, _size div 36);
    buffer_delete(_b);
    vertex_freeze(_v);
    return _v;
}
function demo_box_at(_x, _y, _z, _w, _d, _h, _color = c_white)
{
    var _m = fracture_model_create_box(_w, _d, _h, _color);
    fracture_model_transform(_m, matrix_build(_x, _y, _z, 0, 0, 0, 1, 1, 1));
    return _m;
}
