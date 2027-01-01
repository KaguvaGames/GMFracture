// The guardian: a stone giant whose inside is still melted. It bursts, or the sword cuts it in two

/// The model in datafiles/guardian.bin, made by tools/make_guardian.py: places, normals, bronze or stone, how open each corner is
function guardian_model(_file)
{
    var _b = buffer_decompress(_file);
    if (_b < 0 || buffer_peek(_b, 0, buffer_u32) != 0x32415547) return -1;
    var _n = buffer_peek(_b, 4, buffer_u32), _f = buffer_peek(_b, 8, buffer_u32), _lo = [], _size = [];
    for (var _i = 0; _i < 3; _i++)
    {
        _lo[_i] = buffer_peek(_b, 12 + _i * 4, buffer_f32);
        _size[_i] = (buffer_peek(_b, 24 + _i * 4, buffer_f32) - _lo[_i]) / 65535;
    }
    // each corner once, then each triangle copies its three
    var _at = 36, _normals = _at + _n * 6, _looks = _normals + _n * 3, _index = _looks + _n, _one = buffer_create(_n * 36, buffer_fixed, 1), _all = buffer_create(_f * 108, buffer_fixed, 1);
    for (var _i = 0; _i < _n; _i++)
    {
        for (var _k = 0; _k < 3; _k++) buffer_write(_one, buffer_f32, _lo[_k] + buffer_peek(_b, _at + _i * 6 + _k * 2, buffer_u16) * _size[_k]);
        for (var _k = 0; _k < 3; _k++) buffer_write(_one, buffer_f32, buffer_peek(_b, _normals + _i * 3 + _k, buffer_s8) / 127);
        var _look = buffer_peek(_b, _looks + _i, buffer_u8);
        buffer_write(_one, buffer_u32, $ff0000ff | ((_look & 1) * $ff00) | ((_look & 254) << 16));
        buffer_write(_one, buffer_f32, 0);
        buffer_write(_one, buffer_f32, 0);
    }
    for (var _i = 0; _i < _f * 3; _i++) jolt_buffer_copy(_one, buffer_peek(_b, _index + _i * 2, buffer_u16) * 36, 36, _all, _i * 36);
    var _m = fracture_model_from_buffer(_all);
    fracture_model_set_inside(_m, c_black, 1);
    buffer_delete(_b);
    buffer_delete(_one);
    buffer_delete(_all);
    return _m;
}

/// _film: "" to play, "burst" or "cut" for a film
function DemoGuardianPage(_film = "") constructor
{
    title = "The guardian";
    film = _film;
    auto = _film != "";
    time = 0;
    clock = 0;
    opened = current_time;
    speed = [];
    look = { yaw: 262, high: 2.0, far: 17.5 };
    world = undefined;
    stage = new DemoRichStage(17, Mood.Evening);
    stage.fov = 40;
    ruins = undefined;
    from = undefined;
    line = [0, 0, 0, 0];
    flash = 0;
    state = 0;     // 0 whole, 1 cracks, 2 in pieces
    since = 0;
    slow = 1;
    shake = 0;
    fixed = [];
    var _m = fracture_model_create_lathe([0, -1, 260, -1, 260, 0, 0, 0], 48);
    array_push(fixed, [demo_vbuff(_m), Rich.Plaza]);
    _m = fracture_model_create_lathe([0, 0, 5.2, 0, 5.2, 0.42, 5.12, 0.5, 4.5, 0.5, 4.5, 0.92, 4.42, 1.0, 3.9, 1.0, 3.9, 1.42, 3.8, 1.5, 0, 1.5], 8, #ff00ff, 20);
    array_push(fixed, [demo_vbuff(_m), Rich.Guardian]);
    // old stones around the place
    random_set_seed(8);
    for (var _i = 0; _i < 9; _i++)
    {
        var _a = 20 + _i * 40 + random_range(-5, 5);
        if (abs(angle_difference(_a, 262)) < 28) continue;
        var _w = random_range(1.5, 2.1), _h = random_range(4.5, 7.5);
        _m = fracture_model_create_lathe([0, -0.5, _w * 0.72, -0.5, _w * 0.70, _h * 0.55, _w * 0.58, _h, _w * 0.40, _h + 0.5, 0, _h + 0.35], 5, #ff00ff, 10);
        fracture_model_transform(_m, matrix_build(dcos(_a) * 15.5, dsin(_a) * 15.5, 0, random_range(-4, 4), random_range(-4, 4), random(360), 1, 0.7, 1));
        array_push(fixed, [demo_vbuff(_m), Rich.Guardian]);
    }

    static build = function()
    {
        if (world != undefined || obj_fr_app.guardian_file == -1) return;
        random_set_seed(4);
        ruins = new DemoRuins(stage, 640, 24, 6, 0.55);
        world = ruins.world;
        ruins.dust_color = #b09a8c;
        for (var _i = 0; _i < 3; _i++) jolt_body_create(world, jolt_shape_create_cylinder(5.2 - _i * 0.65, 0.5 * (_i + 1), 2), JoltBody.Static, 0, 0, 0.25 * (_i + 1), 0, 0, 0);
        model = guardian_model(obj_fr_app.guardian_file);
        var _began = get_timer(), _models = fracture_model_break(model, { count: demo_small() ? 110 : 260, pattern: FracturePattern.Impact, x: 0, y: -0.6, z: 5.9, radius: 2.6, seed: 3 });
        break_ms = (get_timer() - _began) / 1000;
        object = ruins.add(_models, { kind: Rich.Guardian, z: 1.5, whole: fracture_model_to_vbuff(model) });
        ruins.objects[object].links.anchor(-9, -9, -9, 9, 9, 2.2);
        pieces = array_length(_models);
        ruins.ready();
        halves = [];
        time = 0;
        state = 0;
        since = 0;
        slow = 1;
        shake = 0;
        stage.heat = 1;
        stage.lamp = [0, -1.5, 7, 0];
        events = film == "cut" ? [[0.55, "cut"]] : (film == "burst" || !auto ? [[film == "burst" ? 0.05 : 0.8, "ball"]] : []);
    };
    /// The pieces move a little apart, and the heat shows between them
    static open_up = function(_much)
    {
        var _o = ruins.objects[object];
        for (var _k = 0; _k < _o.count; _k++)
        {
            if (ruins.body[_k] <= 0) continue;
            var _h = ruins.homes[_k], _l = max(0.5, point_distance_3d(0, 0, 7.2, _h[0], _h[1], _h[2])), _s = _much * (1.5 + 2.2 * exp(-_l * 0.35)) / _l, _b = 0.012 * _much * 8;
            ruins.place(_k, _h[0] + _h[0] * _s + random_range(-_b, _b), _h[1] + (_h[1] + 0.3) * _s + random_range(-_b, _b), _h[2] + (_h[2] - 7.2) * _s * 0.6 + random_range(-_b, _b) * 0.5);
        }
    };
    static burst = function()
    {
        state = 2;
        since = 0;
        shake = 1;
        var _o = ruins.objects[object];
        ruins.show_pieces(_o);
        for (var _k = 0; _k < _o.count; _k++)
        {
            var _h = ruins.homes[_k], _x = _h[0], _y = _h[1] + 0.2, _z = _h[2] - 6.9, _l = max(0.4, point_distance_3d(0, 0, 0, _x, _y, _z)), _s = (3.0 + 13 * exp(-_l * 0.42)) * random_range(0.7, 1.35);
            _o.links.held[_k] = false;
            ruins.let_go(_k, _x / _l * _s, _y / _l * _s - 1.2, _z / _l * _s + 2.2 * exp(-_l * 0.2), 130);
            if (_k mod 3 == 0) stage.puff(_h[0], _h[1], _h[2], 1.2, _x / _l * 4, _y / _l * 4, _z / _l * 3 + 0.6, #9a8478);
        }
        repeat (demo_small() ? 120 : 420)
        {
            var _a = random(360), _e = random_range(-35, 80), _v = random_range(3, 17);
            stage.spark(random_range(-0.6, 0.6), random_range(-0.6, 0.4), 7.3 + random_range(-1, 1), dcos(_a) * dcos(_e) * _v, dsin(_a) * dcos(_e) * _v, dsin(_e) * _v, random_range(0.02, 0.055), 2.6, choose(#ff9a3c, #ffc060, #ff6a20));
        }
    };
    /// The sword: both halves are broken while they are cut, the upper one is one body that slides down the cut
    static cut = function(_px, _py, _pz, _nx, _ny, _nz)
    {
        if (state != 0) return;
        if (_nz < 0)
        {
            _nx = -_nx;
            _ny = -_ny;
            _nz = -_nz;
        }
        var _began = get_timer(), _two = fracture_model_slice(model, _px, _py, _pz - 1.5, _nx, _ny, _nz);
        cut_ms = (get_timer() - _began) / 1000;
        if (array_length(_two) < 2 || _two[0] == 0 || _two[1] == 0)
        {
            fracture_models_destroy(_two);
            return;
        }
        ruins.destroy();
        ruins = new DemoRuins(stage, 640, 24, 6, 0.55);
        world = ruins.world;
        ruins.dust_color = #b09a8c;
        for (var _i = 0; _i < 3; _i++) jolt_body_create(world, jolt_shape_create_cylinder(5.2 - _i * 0.65, 0.5 * (_i + 1), 2), JoltBody.Static, 0, 0, 0.25 * (_i + 1), 0, 0, 0);
        var _low = ruins.add(fracture_model_break(_two[1], { count: demo_small() ? 50 : 90, seed: 2 }), { kind: Rich.Guardian, z: 1.5, whole: fracture_model_to_vbuff(_two[1]) });
        ruins.objects[_low].links.anchor(-9, -9, -9, 9, 9, 90);
        object = ruins.add(fracture_model_break(_two[0], { count: demo_small() ? 50 : 110, seed: 6 }), { kind: Rich.Guardian, z: 1.5 });
        fracture_models_destroy(_two);
        ruins.ready();
        for (var _k = 0; _k < ruins.mesh.pieces; _k++) if (ruins.body[_k] > 0) jolt_body_set(ruins.body[_k], JoltBodyParam.Friction, 0.02);
        var _l = point_distance_3d(0, 0, 0, _nx, _ny, _nz), _d = max(0.05, point_distance(0, 0, _nx, _ny)); // down along the cut
        top = ruins.drop(ruins.objects[object], -1000, [_nx / _d * 1.1, _ny / _d * 1.1, -0.2], [0, 0, 0]);
        if (top != undefined)
        {
            jolt_body_set(top.body, JoltBodyParam.Friction, 0.02);
            top.wait = 0.5;
            top.jump = 3.0;
        }
        state = 3;
        since = 0;
        flash = 1;
        repeat (demo_small() ? 50 : 200)
        {
            var _r = random_range(-2.4, 2.4), _q = random_range(-1.2, 1.2), _v = random_range(2, 9);
            var _tx = -_ny / _d, _ty = _nx / _d; // level, along the cut
            stage.spark(_px + _tx * _r, _py + _ty * _r + _q, _pz - (_nx * _tx * _r + _ny * (_ty * _r + _q)) / _nz, _nx * 3 + random_range(-3, 3), -_v, random_range(-1, 5), random_range(0.015, 0.04), 1.6, choose(#ff9a3c, #ffc060));
        }
    };

    static step = function(_seconds)
    {
        build();
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds);
        clock += _dt;
        stage.time = clock;
        flash = max(0, flash - _dt * 2.4);
        shake = max(0, shake - _dt * 1.1);
        if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && time >= events[0][0])
            {
                var _e = events[0];
                array_delete(events, 0, 1);
                if (_e[1] == "ball") ruins.throw_ball(-9, -17, 3.5, 0, -0.5, 7.4, 46);
                else
                {
                    line = [0.24, 0.66, 0.73, 0.27];
                    cut(0, 0, 6.35, 0.50, -0.10, 0.86);
                }
            }
        }
        else
        {
            demo_around(look, _dt, 0.8, 16);
            var _x = device_mouse_x_to_gui(0) / DEMO_W, _y = device_mouse_y_to_gui(0) / DEMO_H;
            if (demo_clicked()) from = [_x, _y];
            if (mouse_check_button_released(mb_left) && from != undefined)
            {
                var _a = stage.ray(from[0], from[1]), _b = stage.ray(_x, _y), _e = stage.eye;
                if (point_distance(from[0] * DEMO_W, from[1] * DEMO_H, _x * DEMO_W, _y * DEMO_H) > 60)
                {
                    line = [from[0], from[1], _x, _y];
                    flash = 1;
                    var _n = [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]], _l = point_distance_3d(0, 0, 0, _n[0], _n[1], _n[2]);
                    cut(_e[0], _e[1], _e[2], _n[0] / _l, _n[1] / _l, _n[2] / _l);
                }
                else ruins.throw_ball(_e[0] + _b[0] * 2, _e[1] + _b[1] * 2, _e[2] + _b[2] * 2, _e[0] + _b[0] * 18, _e[1] + _b[1] * 18, _e[2] + _b[2] * 18, 46);
                from = undefined;
            }
            if (keyboard_check_pressed(ord("R"))) return again();
        }
        since += _dt;
        // a hit: first the cracks glow, then it bursts
        if (state == 0) for (var _i = 0; _i < 6; _i++)
        {
            var _b = ruins.balls[_i];
            if (!jolt_body_get(_b, JoltBodyParam.Enabled)) continue;
            var _t = jolt_body_get_transform(_b);
            if (point_distance(_t.x, _t.y, 0, 0) < 2.9 && _t.z > 1.5 && _t.z < 12)
            {
                state = 1;
                since = 0;
                shake = 0.5;
                var _v = demo_array(jolt_body_get_velocity(_b));
                jolt_body_set_velocity(_b, _v[0] * -0.12, _v[1] * -0.2, 3);
                ruins.show_pieces(ruins.objects[object]);
                repeat (60) stage.spark(_t.x, _t.y, _t.z, random_range(-7, 7), random_range(-9, 1), random_range(-3, 8), 0.035, 1.2, #ffc060);
                repeat (8) stage.puff(_t.x, _t.y, _t.z, 0.7, random_range(-3, 3), random_range(-4, 0), random_range(-1, 3), #9a8478);
                break;
            }
        }
        if (state == 1)
        {
            open_up(0.16 * power(min(1, since / 0.75), 2) + 0.02);
            stage.lamp[3] = 3 * power(min(1, since / 0.75), 2);
            stage.heat = lerp(0.8, 1.15, min(1, since / 0.75));
            if (since > 0.75) burst();
        }
        slow = state == 2 ? (since < 2.9 ? 0.20 : min(1, 0.20 + (since - 2.9) * 0.8)) : (state == 3 ? (since < 1.2 ? 0.55 : 1) : 1);
        if (state >= 2)
        {
            stage.lamp[3] = (state == 2 ? 6 : 1.5) * exp(-since * 0.55);
            if (state == 2) stage.heat = lerp(0.42, 1.15, exp(-max(0, since - 1.5) * 0.35));
            else stage.heat = lerp(0.6, 1.0, exp(-since * 0.15));
        }
        _dt *= slow;
        time += _dt;
        if (state == 1) // the pieces are placed by open_up
        {
            jolt_world_update(world, _dt);
            jolt_body_matrix(ruins.balls[0]);
        }
        else ruins_step(_dt);
        stage.step_dust(_dt);
        stage.step_sparks(_dt);
        var _far = look.far, _yaw = look.yaw, _high = look.high, _up = 6.3;
        if (film == "burst")
        {
            _far = 16.2 - 0.25 * clock;
            _yaw = 254 + clock * 2.2;
            _high = 1.5 + clock * 0.16;
            _up = 6.6 - 0.16 * clock;
        }
        if (film == "cut")
        {
            _far = 16.5 + 0.1 * clock;
            _yaw = 276 - clock * 2.6;
            _high = 2.4 + clock * 0.18;
            _up = 6.2 - 0.18 * clock;
        }
        var _side = film == "cut" ? 3.4 * smooth_step((clock - 0.9) / 3.2) : 0;
        var _s = shake * shake * 0.16;
        stage.eye = [dcos(_yaw) * _far + random_range(-_s, _s), dsin(_yaw) * _far, _high + random_range(-_s, _s)];
        stage.to = [_side + random_range(-_s, _s), 0, _up + random_range(-_s, _s)];
    };
    static ruins_step = function(_dt)
    {
        // here a ball doesn't go through: it makes the guardian burst
        if (state < 2)
        {
            ruins.updates++;
            jolt_world_update(world, _dt);
            jolt_world_write_matrices(world, ruins.places, 0, 0, false);
        }
        else ruins.step(_dt);
    };
    static draw_all = function()
    {
        for (var _i = 0; _i < array_length(fixed); _i++) stage.draw_one(fixed[_i][0], matrix_build_identity(), fixed[_i][1]);
        ruins.draw();
        ruins.draw_balls();
    };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), 0, 0, 5);
        demo_blade(stage, from, line, flash);
    };
    static draw = function()
    {
        demo_strip();
        if (world == undefined) return;
        demo_text(24, 646, $"{ruins.mesh.pieces} pieces. {jolt_world_get(world, JoltWorldParam.MovingBodies)} moving, {fps} fps", c_white, 22);
        demo_text(24, 678, "Click: an iron ball    Hold and draw a line: cut it in two    R: again    arrows: around", #ffe9cc, 22);
        if (demo_button(DEMO_W - 150, 8, 138, 50, "Again")) again();
    };
    static again = function()
    {
        close();
        build();
    };
    static close = function()
    {
        if (world == undefined) return;
        ruins.destroy();
        fracture_model_destroy(model);
        world = undefined;
        stage.puffs = [];
        stage.sparks = [];
    };
    static clean = function()
    {
        close();
        for (var _i = 0; _i < array_length(fixed); _i++) vertex_delete_buffer(fixed[_i][0]);
        stage.destroy();
    };
    build();
}

/// 0 to 1, slow at both ends
function smooth_step(_t)
{
    _t = clamp(_t, 0, 1);
    return _t * _t * (3 - 2 * _t);
}

/// The flash of the sword over the picture: the line that is being drawn, or the last one while it fades
function demo_blade(_stage, _from, _line, _flash)
{
    var _l = _from != undefined ? [_from[0], _from[1], device_mouse_x_to_gui(0) / DEMO_W, device_mouse_y_to_gui(0) / DEMO_H] : _line, _s = _from != undefined ? 0.5 : _flash;
    if (_s <= 0) return;
    var _w = surface_get_width(application_surface), _h = surface_get_height(application_surface);
    _stage.flat(_w, _h);
    var _d = point_direction(_l[0] * _w, _l[1] * _h, _l[2] * _w, _l[3] * _h) + 90, _k = _s * _h / 160, _x = (_l[0] + _l[2]) / 2 * _w, _y = (_l[1] + _l[3]) / 2 * _h;
    gpu_set_blendmode(bm_add);
    for (var _i = 0; _i < 3; _i++)
    {
        var _t = _k * (_i == 0 ? 5 : (_i == 1 ? 2.2 : 0.8)), _c = _i < 2 ? #ffc890 : c_white;
        draw_set_alpha(_i == 0 ? 0.12 : (_i == 1 ? 0.35 : 0.95));
        draw_triangle_color(_l[0] * _w, _l[1] * _h, _x + lengthdir_x(_t, _d), _y + lengthdir_y(_t, _d), _x - lengthdir_x(_t, _d), _y - lengthdir_y(_t, _d), _c, _c, _c, false);
        draw_triangle_color(_l[2] * _w, _l[3] * _h, _x + lengthdir_x(_t, _d), _y + lengthdir_y(_t, _d), _x - lengthdir_x(_t, _d), _y - lengthdir_y(_t, _d), _c, _c, _c, false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    _stage.solid_again();
}
