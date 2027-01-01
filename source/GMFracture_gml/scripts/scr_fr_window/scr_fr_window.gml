// The window: coloured glass, broken with FracturePattern.Glass. The demo's shaders let the sun through each piece, wherever it flies

/// A part of a ceiling or arch: points [x, z...] from left to right, from y1 to y2, seen from below
function window_strip(_points, _y1, _y2)
{
    static _corners = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
    var _n = array_length(_points) div 2 - 1, _b = buffer_create(_n * 216, buffer_fixed, 1);
    for (var _i = 0; _i < _n; _i++)
    {
        var _dx = _points[_i * 2 + 2] - _points[_i * 2], _dz = _points[_i * 2 + 3] - _points[_i * 2 + 1], _l = point_distance(0, 0, _dx, _dz);
        for (var _k = 0; _k < 12; _k += 2)
        {
            var _a = _corners[_k] + _i;
            __fracture_corner(_b, _points[_a * 2], _corners[_k + 1] ? _y2 : _y1, _points[_a * 2 + 1], _dz / _l, 0, -_dx / _l, c_white, 0, 0);
        }
    }
    var _m = fracture_model_from_buffer(_b);
    buffer_delete(_b);
    return _m;
}

function DemoWindowPage(_film = "") constructor
{
    title = "The window";
    auto = _film != "";
    time = 0;
    clock = 0;
    opened = current_time;
    speed = [];
    look = { yaw: 264, high: 2.1, far: 25 };
    stage = new DemoRichStage(17, Mood.Church);
    stage.fov = 50;
    stage.glow = [0.6, 0.35];
    world = undefined;
    fixed = [];

    // the church
    var _stone = [], _m, _arch = [], _rib = [];
    for (var _i = 0; _i <= 24; _i++) // a pointed arch
    {
        var _x = -5.5 + _i * 11 / 24, _r = 8.4, _c = _r - 5.5, _z = sqrt(max(0, _r * _r - sqr(abs(_x) + _c))) * 0.98 + 9;
        array_push(_arch, _x, _z);
        array_push(_rib, _x * 0.95, 9 + (_z - 9) * 0.95);
    }
    array_push(_stone, window_strip(_arch, -18, 12));
    for (var _y = -10; _y <= 10; _y += 5) array_push(_stone, window_strip(_rib, _y - 0.35, _y + 0.35));
    _m = fracture_model_create_lathe([4.55, -0.6, 30, -0.6, 30, 0.6, 4.55, 0.6, 4.55, -0.6], 72); // the wall around the window
    fracture_model_transform(_m, matrix_build(0, 12.2, 8, 90, 0, 0, 1, 1, 1));
    array_push(_stone, _m);
    for (var _i = 0; _i < 2; _i++) // two stone rings
    {
        var _r1 = 4.5 + _i * 0.42, _r2 = 4.86 + _i * 0.42, _out = -0.9 + _i * 0.22;
        _m = fracture_model_create_lathe([_r1, 0, _r1, _out, _r1 + 0.1, _out - 0.1, _r2 - 0.1, _out - 0.1, _r2, _out, _r2, 0], 72, c_white, 50);
        fracture_model_transform(_m, matrix_build(0, 12.1, 8, -90, 0, 0, 1, 1, 1));
        array_push(_stone, _m);
    }
    for (var _s = -1; _s <= 1; _s += 2)
    {
        array_push(_stone, demo_box_at(_s * 10.3, -3, 5, 0.6, 31, 11), demo_box_at(_s * 7.9, -3, 9.5, 4.8, 31, 0.6), demo_box_at(_s * 5.5, -3, 8.5, 0.9, 31, 1.4));
        for (var _y = -10; _y <= 10; _y += 5)
        {
            // a column: a bundle of eight
            _m = fracture_model_create_lathe([0, 0, 1.0, 0, 1.0, 0.45, 0.86, 0.6, 0.66, 0.8, 0.60, 0.9, 0.60, 6.9, 0.66, 7.0, 0.66, 7.1, 0.60, 7.2, 0.78, 7.6, 0.98, 7.85, 0.98, 8.1, 0, 8.1], 64, c_white, 30, function(_a, _z) { return _z > 0.85 && _z < 6.95 ? 0.80 + 0.22 * abs(dcos(_a * 4)) : 1; });
            fracture_model_transform(_m, matrix_build(_s * 5.5, _y, 0, 0, 0, 0, 1, 1, 1));
            array_push(_stone, _m);
        }
    }
    array_push(_stone, demo_box_at(0, -18.2, 9, 40, 0.5, 22));
    array_push(fixed, [demo_merge(_stone), Rich.Church]);
    _m = fracture_model_create_box(40, 40, 1);
    fracture_model_transform(_m, matrix_build(0, 0, -0.5, 0, 0, 0, 1, 1, 1));
    array_push(fixed, [demo_vbuff(_m), Rich.Floor]);
    var _wood = [];
    benches = [];
    for (var _y = -8.6; _y < 6; _y += 1.75) for (var _s = -1; _s <= 1; _s += 2)
    {
        array_push(_wood, demo_box_at(_s * 3.2, _y, 0.52, 2.6, 0.48, 0.08), demo_box_at(_s * 3.2, _y - 0.28, 0.72, 2.6, 0.07, 0.56), demo_box_at(_s * 1.92, _y - 0.05, 0.50, 0.09, 0.62, 1.0), demo_box_at(_s * 4.48, _y - 0.05, 0.50, 0.09, 0.62, 1.0));
        array_push(benches, [_s * 3.2, _y]);
    }
    array_push(fixed, [demo_merge(_wood), Rich.Bench]);
    var _iron = [];
    for (var _i = 0; _i < 4; _i++)
    {
        _m = fracture_model_create_lathe([0, 0, 0.26, 0, 0.26, 0.05, 0.05, 0.14, 0.035, 0.3, 0.035, 1.75, 0.16, 1.85, 0.16, 1.9, 0, 1.9], 16);
        fracture_model_transform(_m, matrix_build(_i mod 2 == 0 ? -4.9 : 4.9, _i < 2 ? 7.5 : -2.5, 0, 0, 0, 0, 1, 1, 1));
        array_push(_iron, _m);
    }
    array_push(fixed, [demo_merge(_iron), Rich.Ball]);
    candle = demo_vbuff(fracture_model_create_lathe([0, -0.32, 0.07, -0.32, 0.07, -0.01, 0.012, 0, 0.05, 0.07, 0.03, 0.15, 0, 0.26], 16, c_white, 60));

    static build = function()
    {
        random_set_seed(6);
        ruins = new DemoRuins(stage, 512, 24, 6, 0.34);
        world = ruins.world;
        ruins.dust_size = 0;
        for (var _i = 0; _i < array_length(benches); _i++) jolt_body_create(world, jolt_shape_create_box(2.7, 0.62, 1.0, -1), JoltBody.Static, benches[_i][0], benches[_i][1] - 0.05, 0.45, 0, 0, 0);
        var _m = fracture_model_create_lathe([0, -0.05, 4.56, -0.05, 4.56, 0.05, 0, 0.05], 72);
        fracture_model_transform(_m, matrix_build(0, 0, 0, 90, 0, 0, 1, 1, 1));
        fracture_model_set_inside(_m, c_black, 1);
        var _began = get_timer(), _models = fracture_model_break(_m, { count: demo_small() ? 120 : 300, pattern: FracturePattern.Glass, x: 0.9, y: 0, z: 0.5, nx: 0, ny: 1, nz: 0, radius: 1.3, seed: 5 });
        break_ms = (get_timer() - _began) / 1000;
        glass = ruins.add(_models, { kind: 0, y: 12, z: 8, density: 2500, least: 0.0005 });
        fracture_model_destroy(_m);
        var _o = ruins.objects[glass];
        for (var _k = 0; _k < _o.count; _k++) _o.links.anchored[_k] = point_distance(0, 8, _o.links.centers[_k][0], _o.links.centers[_k][2]) > 3.95;
        ruins.on_hit = method(self, hit);
        ruins.ready();
        time = 0;
        first = true;
        slow_left = 0;
        stage.glass_left = 1;
        events = [[0.35, 0.9, 8.5, 2.6], [4.9, -2.6, 9.6, -2.2], [6.1, 2.4, 5.6, 1.4]]; // clock, x and z on the window, where it comes from
    };
    /// More of the glass than the ball itself hits comes loose
    static hit = function(_object, _x, _y, _z)
    {
        var _o = ruins.objects[glass], _wide = first ? 2.7 : 2.0, _left = 0;
        slow_left = first ? 3.0 : slow_left;
        first = false;
        for (var _k = 0; _k < _o.count; _k++)
        {
            if (!_o.links.held[_k]) continue;
            var _c = _o.links.centers[_k], _l = point_distance(_x, _z, _c[0], _c[2]);
            if (_l > _wide * random_range(0.7, 1.25))
            {
                _left++;
                continue;
            }
            _o.links.held[_k] = false;
            var _s = exp(-_l * 0.55);
            ruins.let_go(_o.first + _k, (_c[0] - _x) * (1.2 + 1.6 * _s) + random_range(-0.5, 0.5), -2.2 - 11 * _s * random_range(0.5, 1.2), (_c[2] - _z) * (1.1 + 1.4 * _s) + random_range(0, 1.6), 160);
        }
        var _groups = _o.links.fall();
        for (var _k = 0; _k < array_length(_groups); _k++) ruins.make_chunk(_o, ruins.numbers(_o, _groups[_k]), [0, -1.5, 0]);
        stage.glass_left = _left / _o.count;
        repeat (60) stage.spark(_x, 11.8, _z, random_range(-5, 5), random_range(-14, -2), random_range(-4, 6), random_range(0.008, 0.02), 1.6, choose(#cfe8ff, c_white, #ffe0b0));
    };
    static step = function(_seconds)
    {
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds);
        clock += _dt;
        stage.time = clock;
        if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && clock >= events[0][0])
            {
                var _e = events[0];
                array_delete(events, 0, 1);
                ruins.throw_ball(_e[1] + _e[3], 24, _e[2] + 3, _e[1], 12, _e[2], 34);
            }
        }
        else
        {
            demo_around(look, _dt, 0.6, 8);
            look.yaw = clamp(look.yaw, 248, 292);
            if (demo_clicked())
            {
                var _d = stage.ray(device_mouse_x_to_gui(0) / DEMO_W, device_mouse_y_to_gui(0) / DEMO_H), _e = stage.eye, _t = (12 - _e[1]) / max(0.01, _d[1]), _x = _e[0] + _d[0] * _t, _z = _e[2] + _d[2] * _t;
                // through the window from outside, or an ordinary ball from here
                if (point_distance(_x, _z, 0, 8) < 4.4) ruins.throw_ball(_x + 1.5, 24, _z + 3, _x, 12, _z, 34);
                else ruins.throw_ball(_e[0] + _d[0], _e[1] + _d[1], _e[2] + _d[2], _e[0] + _d[0] * 18, _e[1] + _d[1] * 18, _e[2] + _d[2] * 18, 30);
            }
            if (keyboard_check_pressed(ord("R"))) return again();
        }
        slow_left = max(0, slow_left - _dt);
        _dt *= slow_left > 0 ? lerp(1, 0.20, min(1, slow_left * 1.5)) : 1;
        time += _dt;
        ruins.step(_dt);
        stage.step_sparks(_dt);
        if (auto)
        {
            stage.eye = [-2.6 + clock * 0.24, -12.4 + clock * 0.26, 1.9 + clock * 0.05];
            stage.to = [0.35 - clock * 0.02, 12, 6.7 - clock * 0.14];
        }
        else
        {
            stage.eye = [dcos(look.yaw) * look.far * 0.9, 12 + dsin(look.yaw) * look.far, look.high];
            stage.to = [0.3, 12, 6.6];
        }
    };
    static draw_all = function()
    {
        for (var _i = 0; _i < array_length(fixed); _i++) stage.draw_one(fixed[_i][0], matrix_build_identity(), fixed[_i][1]);
        if (!stage.depths) for (var _i = 0; _i < 4; _i++) stage.draw_one(candle, matrix_build(_i mod 2 == 0 ? -4.9 : 4.9, _i < 2 ? 7.5 : -2.5, 2.2, 0, 0, 0, 1, 1, 1 + 0.10 * sin(clock * 11 + _i * 2)), Rich.Candle);
        ruins.draw_balls();
    };
    static draw_glass = function() { ruins.draw(); };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), 0, 2, 5, method(self, draw_glass));
    };
    static draw = function()
    {
        demo_strip();
        demo_text(24, 646, $"{ruins.mesh.pieces} pieces of glass, broken in {string_format(break_ms, 0, 0)} ms before the first ball. {fps} fps", c_white, 22);
        demo_text(24, 678, "Click the window: a ball comes through it    R: new glass    arrows: around", #ffe9cc, 22);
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
        world = undefined;
        stage.puffs = [];
        stage.sparks = [];
    };
    static clean = function()
    {
        close();
        for (var _i = 0; _i < array_length(fixed); _i++) vertex_delete_buffer(fixed[_i][0]);
        vertex_delete_buffer(candle);
        stage.destroy();
    };
    build();
}
