// The studio: a stone with crystals inside that breaks again and again, and a vase that comes together again with gold between its pieces

/// A model with a smaller copy of itself taken out of its middle
function studio_hollow(_m, _inner)
{
    var _size = fracture_model_get_size(_m, FracturePart.All), _b = buffer_create(_size * 2, buffer_fixed, 1), _in = fracture_model_copy(_m);
    fracture_model_write(_m, FracturePart.All, 0, 0, 0, _b, 0);
    fracture_model_transform(_in, matrix_build(0, 0, 0, 0, 0, 0, _inner, _inner, _inner));
    fracture_model_write(_in, FracturePart.All, 0, 0, 0, _b, _size);
    for (var _i = _size; _i < _size * 2; _i += 108) for (var _k = 0; _k < 36; _k += 4)
    {
        var _v = buffer_peek(_b, _i + 36 + _k, buffer_u32);
        buffer_poke(_b, _i + 36 + _k, buffer_u32, buffer_peek(_b, _i + 72 + _k, buffer_u32));
        buffer_poke(_b, _i + 72 + _k, buffer_u32, _v);
    }
    for (var _i = _size; _i < _size * 2; _i += 36) for (var _k = 12; _k < 24; _k += 4) buffer_poke(_b, _i + _k, buffer_f32, -buffer_peek(_b, _i + _k, buffer_f32));
    fracture_model_destroy(_in);
    fracture_model_destroy(_m);
    _m = fracture_model_from_buffer(_b);
    buffer_delete(_b);
    return _m;
}
/// Points x, z... of an outline -> more points on a smooth line through them
function studio_smooth(_p, _n)
{
    var _r = [], _c = array_length(_p) div 2;
    for (var _i = 0; _i < _c - 1; _i++) for (var _k = 0; _k < _n; _k++)
    {
        var _t = _k / _n, _a = max(0, _i - 1) * 2, _b = _i * 2, _d = _i * 2 + 2, _e = min(_c - 1, _i + 2) * 2;
        for (var _q = 0; _q < 2; _q++) array_push(_r, 0.5 * (2 * _p[_b + _q] + (_p[_d + _q] - _p[_a + _q]) * _t + (2 * _p[_a + _q] - 5 * _p[_b + _q] + 4 * _p[_d + _q] - _p[_e + _q]) * _t * _t + (3 * _p[_b + _q] - _p[_a + _q] - 3 * _p[_d + _q] + _p[_e + _q]) * _t * _t * _t));
    }
    array_push(_r, _p[_c * 2 - 2], _p[_c * 2 - 1]);
    return _r;
}
/// The turn of a matrix in a buffer as a quaternion [x, y, z, w]
function studio_turn(_b, _at)
{
    var _m = [];
    for (var _i = 0; _i < 12; _i++) _m[_i] = buffer_peek(_b, _at + _i * 4, buffer_f32);
    var _t = _m[0] + _m[5] + _m[10], _s;
    if (_t > 0)
    {
        _s = sqrt(_t + 1) * 2;
        return [(_m[6] - _m[9]) / _s, (_m[8] - _m[2]) / _s, (_m[1] - _m[4]) / _s, _s / 4];
    }
    if (_m[0] > _m[5] && _m[0] > _m[10])
    {
        _s = sqrt(max(0.0001, 1 + _m[0] - _m[5] - _m[10])) * 2;
        return [_s / 4, (_m[4] + _m[1]) / _s, (_m[8] + _m[2]) / _s, (_m[6] - _m[9]) / _s];
    }
    if (_m[5] > _m[10])
    {
        _s = sqrt(max(0.0001, 1 + _m[5] - _m[0] - _m[10])) * 2;
        return [(_m[4] + _m[1]) / _s, _s / 4, (_m[9] + _m[6]) / _s, (_m[8] - _m[2]) / _s];
    }
    _s = sqrt(max(0.0001, 1 + _m[10] - _m[0] - _m[5])) * 2;
    return [(_m[8] + _m[2]) / _s, (_m[9] + _m[6]) / _s, _s / 4, (_m[1] - _m[4]) / _s];
}

/// _what: "geode" or "vase"
function DemoStudioPage(_what, _film = "") constructor
{
    title = _what == "vase" ? "The golden seams" : "The geode";
    what = _what;
    auto = _film != "";
    time = 0;
    clock = 0;
    opened = current_time;
    speed = [];
    look = { yaw: 262, high: 3.4, far: 10.5 };
    stage = new DemoRichStage(8, Mood.Studio);
    stage.fov = 34;
    stage.glow = [1, 0.5];
    world = undefined;
    ruins = undefined;
    flash = 0;
    line = [0, 0, 0, 0];
    from = undefined;
    slow_left = 0;
    cut_ms = 0;
    #macro STUDIO_MOST 420
    places = buffer_create((STUDIO_MOST + 8) * 64, buffer_fixed, 4);
    fixed = [];
    top = _what == "vase" ? 1.0 : 0.7;
    array_push(fixed, [demo_vbuff(fracture_model_create_lathe([0, -1, 90, -1, 90, 0, 0, 0], 48, #ff0000)), Rich.Studio]);
    var _r = _what == "vase" ? 1.7 : 4.6;
    array_push(fixed, [demo_vbuff(fracture_model_create_lathe([0, 0, _r, 0, _r, top - 0.1, _r - 0.1, top, 0, top], 96, c_white, 20)), Rich.Studio]);
    stand = _r;
    ball = demo_vbuff(fracture_model_create_lathe(demo_ball_outline(0.42, 20), 36));
    shell = -1;

    static build = function()
    {
        random_set_seed(3);
        time = 0;
        slow_left = 0;
        items = [];
        slots = array_create(STUDIO_MOST, false);
        if (what == "vase")
        {
            build_vase();
            return;
        }
        world = jolt_world_create_def({ gravity_z: -9.81, max_bodies: 2048, max_contacts: 20000 });
        jolt_body_create(world, jolt_shape_create_box(100, 100, 2, -1), JoltBody.Static, 0, 0, -1, 0, 0, 0);
        jolt_body_create(world, jolt_shape_create_cylinder(stand, top, 2), JoltBody.Static, 0, 0, top / 2, 0, 0, 0);
        var _m = fracture_model_create_lathe(demo_ball_outline(1.6, demo_small() ? 24 : 40), demo_small() ? 40 : 72, c_white, 60, function(_a, _z)
        {
            return 1 + 0.045 * dsin(_a * 3 + _z * 90) + 0.035 * dsin(_a * 5 - _z * 130 + 40) + 0.022 * dsin(_a * 11 + _z * 260);
        });
        _m = studio_hollow(_m, 0.34);
        fracture_model_set_inside(_m, c_black, 1);
        add_item(_m, [0, 0, top + 1.58], [0, 0, 0], [0, 0, 0], [0, 0, 0], false);
        balls = [];
        var _shape = jolt_shape_create_sphere(0.42);
        jolt_shape_set(_shape, JoltShapeParam.Density, 7000);
        for (var _i = 0; _i < 4; _i++)
        {
            var _b = jolt_body_create_def(world, { shape: _shape, z: -30 - _i * 2, slot: STUDIO_MOST + _i, bullet: true, friction: 0.5, bounce: 0.25 });
            jolt_body_set(_b, JoltBodyParam.Enabled, 0);
            array_push(balls, _b);
        }
        next_ball = 0;
        events = [[0.30, "cut"], [3.3, "ball", -1.35, -0.4], [4.5, "ball", 1.45, -0.3], [5.9, "ball", -0.5, -1.0], [7.1, "ball", 0.9, -0.9]];
    };
    static add_item = function(_model, _at, _angles, _v, _turn, _moves = true)
    {
        var _slot = 0, _info = fracture_model_get_info(_model);
        while (_slot < STUDIO_MOST && slots[_slot]) _slot++;
        if (_slot >= STUDIO_MOST || _info.volume < 0.0002)
        {
            fracture_model_destroy(_model);
            return undefined;
        }
        var _c = _info.center, _shape = demo_hull(_model, _c, 40);
        if (_shape <= 0)
        {
            fracture_model_destroy(_model);
            return undefined;
        }
        slots[_slot] = true;
        var _b = jolt_body_create_def(world, { shape: _shape, type: _moves ? JoltBody.Dynamic : JoltBody.Static, x: _at[0], y: _at[1], z: _at[2], rx: _angles[0], ry: _angles[1], rz: _angles[2], slot: _slot, friction: 0.6, bounce: 0.1 });
        if (_moves)
        {
            jolt_body_set_velocity(_b, _v[0], _v[1], _v[2]);
            jolt_body_set_turn(_b, _turn[0], _turn[1], _turn[2]);
        }
        var _w = _info.bounds;
        array_push(items, { model: _model, center: _c, body: _b, shape: _shape, mesh: fracture_model_to_vbuff(_model, FracturePart.All, _c[0], _c[1], _c[2]), size: point_distance_3d(_w[0], _w[1], _w[2], _w[3], _w[4], _w[5]) / 2, slot: _slot, volume: _info.volume });
        return _b;
    };
    static remove_item = function(_i)
    {
        var _t = items[_i];
        jolt_body_destroy(_t.body);
        jolt_shape_destroy(_t.shape);
        fracture_model_destroy(_t.model);
        vertex_delete_buffer(_t.mesh);
        slots[_t.slot] = false;
        array_delete(items, _i, 1);
    };
    /// The pieces of an item take its place
    static replace = function(_i, _models, _x, _y, _z, _push)
    {
        var _t = items[_i], _p = jolt_body_get_transform(_t.body), _v = demo_array(jolt_body_get_velocity(_t.body)), _c = _t.center, _list = [];
        for (var _k = 0; _k < array_length(_models); _k++)
        {
            var _m = fracture_model_get_info(_models[_k]).center;
            array_push(_list, demo_array(jolt_body_to_world(_t.body, _m[0] - _c[0], _m[1] - _c[1], _m[2] - _c[2])));
        }
        remove_item(_i);
        for (var _k = 0; _k < array_length(_models); _k++)
        {
            var _at = _list[_k], _l = max(0.25, point_distance_3d(_x, _y, _z, _at[0], _at[1], _at[2])), _s = _push * exp(-_l * 0.7) / _l;
            add_item(_models[_k], _at, [_p.rx, _p.ry, _p.rz], [_v[0] * 0.5 + (_at[0] - _x) * _s, _v[1] * 0.5 + (_at[1] - _y) * _s, abs(_at[2] - _z) * _s * 0.7 + random(1) * _push * 0.16], [random_range(-120, 120), random_range(-120, 120), random_range(-120, 120)]);
        }
    };
    /// Everything near a place breaks, also what was broken before
    static smash = function(_x, _y, _z, _radius, _push)
    {
        var _began = get_timer(), _n = array_length(items), _any = false;
        for (var _i = _n - 1; _i >= 0; _i--)
        {
            var _t = items[_i], _p = jolt_body_get_transform(_t.body);
            if (point_distance_3d(_p.x, _p.y, _p.z, _x, _y, _z) > _radius + _t.size * 0.7 || _t.volume < 0.004) continue;
            var _o = demo_array(jolt_body_to_local(_t.body, _x, _y, _z)), _c = _t.center;
            var _models = fracture_model_break(_t.model, { count: clamp(round(8 + _t.volume * 5), 4, 26), pattern: FracturePattern.Impact, x: _o[0] + _c[0], y: _o[1] + _c[1], z: _o[2] + _c[2], radius: max(0.3, _t.size * 0.5), seed: irandom(9999) });
            if (array_length(_models) < 2)
            {
                fracture_models_destroy(_models);
                continue;
            }
            _any = true;
            replace(_i, _models, _x, _y, _z, _push);
        }
        if (!_any) return false;
        cut_ms = (get_timer() - _began) / 1000;
        repeat (26) stage.puff(_x + random_range(-0.5, 0.5), _y + random_range(-0.5, 0.5), _z + random_range(-0.3, 0.3), 0.32, random_range(-3, 3), random_range(-3, 3), random_range(0, 2), #b0a0c8);
        repeat (70) stage.spark(_x, _y, _z, random_range(-6, 6), random_range(-6, 6), random_range(0, 7), random_range(0.006, 0.016), 1.1, choose(#d8b0ff, #ffffff, #a070ff));
        slow_left = 0.9;
        return true;
    };
    static cut = function(_x, _y, _z, _nx, _ny, _nz)
    {
        var _began = get_timer();
        flash = 1;
        for (var _i = array_length(items) - 1; _i >= 0; _i--)
        {
            var _t = items[_i], _p = jolt_body_get_transform(_t.body), _far = (_p.x - _x) * _nx + (_p.y - _y) * _ny + (_p.z - _z) * _nz;
            if (abs(_far) > _t.size) continue;
            var _o = demo_array(jolt_body_to_local(_t.body, _p.x - _nx * _far, _p.y - _ny * _far, _p.z - _nz * _far)), _q = demo_array(jolt_body_to_local(_t.body, _p.x - _nx * _far + _nx, _p.y - _ny * _far + _ny, _p.z - _nz * _far + _nz)), _c = _t.center;
            var _halves = fracture_model_slice(_t.model, _o[0] + _c[0], _o[1] + _c[1], _o[2] + _c[2], _q[0] - _o[0], _q[1] - _o[1], _q[2] - _o[2]);
            if (array_length(_halves) < 2 || _halves[0] == 0 || _halves[1] == 0)
            {
                fracture_models_destroy(_halves);
                continue;
            }
            var _ends = [];
            for (var _h = 0; _h < 2; _h++) _ends[_h] = demo_array(jolt_body_to_world(_t.body, fracture_model_get_info(_halves[_h]).center[0] - _c[0], fracture_model_get_info(_halves[_h]).center[1] - _c[1], fracture_model_get_info(_halves[_h]).center[2] - _c[2]));
            remove_item(_i);
            for (var _h = 0; _h < 2; _h++)
            {
                var _push = _h == 0 ? 1.0 : -1.0;
                add_item(_halves[_h], _ends[_h], [_p.rx, _p.ry, _p.rz], [_nx * _push * 0.8, _ny * _push * 0.8, 0.3], [_ny * -_push * 62 + 22, _nx * _push * 58, _nx * _push * 16]);
            }
        }
        cut_ms = (get_timer() - _began) / 1000;
        slow_left = 1.2;
        repeat (70) stage.spark(_x + random_range(-0.1, 0.1), _y - 1.2, _z + random_range(-1.5, 1.5), random_range(-2, 2), random_range(-5, 0), random_range(-1, 4), random_range(0.006, 0.018), 1.1, choose(#ffd8a0, #ffffff));
    };
    static drop_ball = function(_x, _y)
    {
        var _b = balls[next_ball];
        next_ball = (next_ball + 1) mod 4;
        jolt_body_set(_b, JoltBodyParam.Enabled, 1);
        jolt_body_set_position(_b, _x, _y, 7.5);
        jolt_body_set_velocity(_b, 0, 0, -15);
    };

    static build_vase = function()
    {
        ruins = new DemoRuins(stage, 160, 8, 4, 0.34);
        world = ruins.world;
        ruins.dust_size = 0;
        jolt_body_create(world, jolt_shape_create_cylinder(stand, top, 2), JoltBody.Static, 0, 0, top / 2, 0, 0, 0);
        var _outside = [0.62, 0, 0.66, 0.10, 0.60, 0.22, 0.70, 0.50, 1.02, 1.10, 1.28, 1.75, 1.34, 2.20, 1.22, 2.66, 0.90, 3.05, 0.62, 3.28, 0.53, 3.48, 0.54, 3.70, 0.72, 4.00], _inside = [0.64, 4.04, 0.45, 3.70, 0.44, 3.48, 0.53, 3.26, 0.82, 2.98, 1.12, 2.60, 1.24, 2.20, 1.18, 1.75, 0.92, 1.14, 0.60, 0.56, 0.46, 0.30];
        _outside = studio_smooth(_outside, demo_small() ? 2 : 4);
        _inside = studio_smooth(_inside, demo_small() ? 2 : 4);
        var _m = fracture_model_create_lathe(array_concat([0, 0], _outside, _inside, [0, 0.26]), demo_small() ? 48 : 96, c_white, 50);
        fracture_model_set_inside(_m, c_black, 1);
        vase = ruins.add(fracture_model_break(_m, { count: 64, pattern: FracturePattern.Impact, x: -1.2, y: -0.4, z: 2.2, radius: 1.3, seed: 11 }), { kind: Rich.Porcelain, z: top, whole: fracture_model_to_vbuff(_m) });
        fracture_model_destroy(_m);
        ruins.objects[vase].links.anchor(-9, -9, -9, 9, 9, 99);
        ruins.ready();
        // the gold: the same vase, a little thinner
        for (var _i = 0; _i < array_length(_outside); _i += 2) _outside[_i] -= 0.022;
        for (var _i = 0; _i < array_length(_inside); _i += 2) _inside[_i] += 0.022;
        _outside[1] += 0.01;
        _outside[array_length(_outside) - 1] -= 0.01;
        if (shell == -1) shell = demo_vbuff(fracture_model_create_lathe(array_concat([0, 0.01], _outside, _inside, [0, 0.24]), demo_small() ? 48 : 96, c_white, 50));
        state = 0;  // 0 whole, 1 broken, 2 comes together, 3 whole again
        since = 0;
        stage.heat = 0.12;
        events = [[0.20, "ball"], [3.7, "gather"]];
    };
    static shatter = function(_x, _y, _z)
    {
        var _o = ruins.objects[vase];
        ruins.show_pieces(_o);
        state = 1;
        since = 0;
        slow_left = 2.3;
        for (var _k = 0; _k < _o.count; _k++)
        {
            var _h = ruins.homes[_k], _l = max(0.3, point_distance_3d(_h[0], _h[1], _h[2], _x, _y, _z)), _s = 7.5 * exp(-_l * 0.55);
            ruins.let_go(_k, (_h[0] - _x) / _l * _s + _h[0] * 0.9, (_h[1] - _y) / _l * _s + _h[1] * 0.9 - 0.3, (_h[2] - _z) / _l * _s * 0.6 + random_range(0.2, 1.8), 150);
        }
        repeat (70) stage.spark(_x, _y, _z, random_range(-6, 6), random_range(-6, 6), random_range(-2, 6), random_range(0.006, 0.014), 1.1, c_white);
    };
    static gather = function()
    {
        if (state != 1) return;
        state = 2;
        since = 0;
        starts = [];
        for (var _i = 0; _i < 4; _i++) jolt_body_set(ruins.balls[_i], JoltBodyParam.Enabled, 0);
        for (var _k = 0; _k < ruins.mesh.pieces; _k++)
        {
            starts[_k] = { x: buffer_peek(ruins.places, _k * 64 + 48, buffer_f32), y: buffer_peek(ruins.places, _k * 64 + 52, buffer_f32), z: buffer_peek(ruins.places, _k * 64 + 56, buffer_f32), q: studio_turn(ruins.places, _k * 64), wait: (ruins.homes[_k][2] - top) / 4 * 1.7 + random(0.25) };
        }
    };
    /// Not physics: each piece goes back to where the break says it was
    static step_gather = function()
    {
        var _n = ruins.mesh.pieces, _b = ruins.places, _all = true;
        for (var _k = 0; _k < _n; _k++)
        {
            var _s = starts[_k], _t = state == 3 ? 1 : clamp((since - _s.wait) / 1.15, 0, 1), _h = ruins.homes[_k];
            if (_t < 1) _all = false;
            _t = _t * _t * (3 - 2 * _t);
            var _q = _s.q, _w = _q[3] < 0 ? -1 : 1, _x = _q[0] * _w * (1 - _t), _y = _q[1] * _w * (1 - _t), _z = _q[2] * _w * (1 - _t), _r = lerp(_q[3] * _w, 1, _t), _l = sqrt(_x * _x + _y * _y + _z * _z + _r * _r), _g = lerp(1, 0.983, _t);
            _x /= _l;
            _y /= _l;
            _z /= _l;
            _r /= _l;
            var _m = [1 - 2 * (_y * _y + _z * _z), 2 * (_x * _y + _z * _r), 2 * (_x * _z - _y * _r), 0, 2 * (_x * _y - _z * _r), 1 - 2 * (_x * _x + _z * _z), 2 * (_y * _z + _x * _r), 0, 2 * (_x * _z + _y * _r), 2 * (_y * _z - _x * _r), 1 - 2 * (_x * _x + _y * _y), 0];
            for (var _i = 0; _i < 12; _i++) buffer_poke(_b, _k * 64 + _i * 4, buffer_f32, _m[_i] * _g);
            var _arc = sin(_t * pi);
            buffer_poke(_b, _k * 64 + 48, buffer_f32, lerp(_s.x, _h[0], _t) + _h[0] * _arc * 0.7);
            buffer_poke(_b, _k * 64 + 52, buffer_f32, lerp(_s.y, _h[1], _t) + _h[1] * _arc * 0.7);
            buffer_poke(_b, _k * 64 + 56, buffer_f32, lerp(_s.z, _h[2], _t) + _arc * 0.5);
        }
        if (_all && state == 2)
        {
            state = 3;
            since = 0;
            for (var _i = 0; _i < 60; _i++) stage.spark(dcos(_i * 6) * 1.35, dsin(_i * 6) * 1.35, top + random_range(0.5, 3.6), dcos(_i * 6) * random_range(0.5, 3), dsin(_i * 6) * random_range(0.5, 3), random_range(0, 2.5), random_range(0.008, 0.02), 1.4, choose(#ffc860, #ffe8a0));
        }
    };

    static step = function(_seconds)
    {
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds), _ray = undefined;
        clock += _dt;
        stage.time = clock;
        flash = max(0, flash - _dt * 2.6);
        if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && clock >= events[0][0])
            {
                var _e = events[0];
                array_delete(events, 0, 1);
                if (_e[1] == "cut")
                {
                    line = [0.515, 0.10, 0.485, 0.84];
                    cut(0, 0, top + 1.6, 0.998, 0.02, 0.03);
                }
                else if (_e[1] == "gather") gather();
                else if (what == "vase") ruins.throw_ball(-8, -4.5, 4.4, -1.2, -0.4, top + 2.2, 26);
                else drop_ball(_e[2], _e[3]);
            }
        }
        else
        {
            demo_around(look, _dt, 0.6, 9);
            var _x = device_mouse_x_to_gui(0) / DEMO_W, _y = device_mouse_y_to_gui(0) / DEMO_H;
            if (demo_clicked()) from = [_x, _y];
            if (mouse_check_button_released(mb_left) && from != undefined)
            {
                var _a = stage.ray(from[0], from[1]), _b = stage.ray(_x, _y), _e = stage.eye, _long = point_distance(from[0] * DEMO_W, from[1] * DEMO_H, _x * DEMO_W, _y * DEMO_H) > 60;
                from = [from[0], from[1], _x, _y];
                if (what == "vase")
                {
                    if (state == 0 || state == 3) ruins.throw_ball(_e[0] + _b[0], _e[1] + _b[1], _e[2] + _b[2], _e[0] + _b[0] * 10, _e[1] + _b[1] * 10, _e[2] + _b[2] * 10, 26);
                    else gather();
                }
                else if (_long)
                {
                    line = from;
                    var _n = [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]], _l = point_distance_3d(0, 0, 0, _n[0], _n[1], _n[2]);
                    cut(_e[0], _e[1], _e[2], _n[0] / _l, _n[1] / _l, _n[2] / _l);
                }
                else
                {
                    var _t = (top + 0.3 - _e[2]) / min(-0.05, _b[2]); // the ball falls on what was clicked
                    var _far = array_length(items) > 1 ? 4 : 1; // and on the whole geode, not behind it
                    drop_ball(clamp(_e[0] + _b[0] * _t, -_far, _far), clamp(_e[1] + _b[1] * _t, -_far, _far));
                }
                from = undefined;
            }
            if (keyboard_check_pressed(ord("R"))) return again();
        }
        slow_left = max(0, slow_left - _dt);
        if (what == "vase")
        {
            since += _dt;
            _dt *= slow_left > 0 ? lerp(1, 0.17, min(1, slow_left * 2)) : 1;
            time += _dt;
            if (state == 0 || state == 3) for (var _i = 0; _i < 4; _i++)
            {
                if (!jolt_body_get(ruins.balls[_i], JoltBodyParam.Enabled)) continue;
                var _t = jolt_body_get_transform(ruins.balls[_i]);
                if (point_distance(_t.x, _t.y, 0, 0) > 1.95 || _t.z < top || _t.z > top + 4.3) continue;
                var _again = state == 3;
                shatter(_t.x, _t.y, _t.z);
                break;
            }
            if (state == 1) ruins.step(_dt);
            else
            {
                ruins.updates++;
                jolt_world_update(world, _dt);
                jolt_world_write_matrices(world, ruins.places, 0, 0, false);
            }
            if (state >= 2) step_gather();
            stage.fog = state == 2 ? clamp((since - 0.75) / 1.7, 0, 1) * 4.3 : (state == 3 ? 9 : -1); // how high the gold reaches
            stage.heat = state == 3 ? 0.10 + 1.1 * exp(-since * 0.9) : (state == 2 ? 0.9 : 0.05);
        }
        else
        {
            _dt *= slow_left > 0 ? 0.35 : 1;
            time += _dt;
            for (var _i = 0; _i < 4; _i++) // a fast ball breaks what it is about to touch
            {
                if (!jolt_body_get(balls[_i], JoltBodyParam.Enabled)) continue;
                var _v = jolt_body_get_velocity(balls[_i]), _t = jolt_body_get_transform(balls[_i]);
                if (_v.z > -9 || _t.z > top + 2.6) continue;
                if (smash(_t.x, _t.y, _t.z - 0.35, 0.75, 6.5)) jolt_body_set_velocity(balls[_i], _v.x * 0.3, _v.y * 0.3, _v.z * 0.45);
            }
            jolt_world_update(world, _dt);
            jolt_world_write_matrices(world, places, 0, 0, true);
        }
        stage.step_dust(_dt);
        stage.step_sparks(_dt);
        var _far = look.far, _yaw = look.yaw, _high = look.high, _up = what == "vase" ? top + 1.75 : top + 1.1;
        if (auto)
        {
            _far = what == "vase" ? 11.2 - clock * 0.16 : 10.6 - clock * 0.08;
            _yaw = 255 + clock * (what == "vase" ? 3.0 : 2.0);
            _high = what == "vase" ? 3.6 - clock * 0.07 : 5.0 + clock * 0.20;
        }
        stage.eye = [dcos(_yaw) * _far, dsin(_yaw) * _far, _high];
        stage.to = [0, 0, _up];
    };
    static draw_all = function()
    {
        for (var _i = 0; _i < array_length(fixed); _i++) if (_i > 0 || !stage.depths) stage.draw_one(fixed[_i][0], matrix_build_identity(), fixed[_i][1]);
        if (what == "vase")
        {
            ruins.draw();
            ruins.draw_balls();
            if (state >= 2 && !stage.depths) stage.draw_one(shell, matrix_build(0, 0, top, 0, 0, 0, 1, 1, 1), Rich.Gold);
            return;
        }
        for (var _i = 0; _i < array_length(items); _i++)
        {
            var _t = items[_i];
            stage.draw_one(_t.mesh, jolt_matrix(places, _t.slot), Rich.Geode, _t.center[0], _t.center[1], _t.center[2]);
        }
        for (var _i = 0; _i < 4; _i++) if (jolt_body_get(balls[_i], JoltBodyParam.Enabled)) stage.draw_one(ball, jolt_matrix(places, STUDIO_MOST + _i), Rich.Iron);
    };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), 0, 0, 2);
        demo_blade(stage, what == "vase" ? undefined : from, line, flash);
    };
    static draw = function()
    {
        demo_strip();
        if (what == "vase")
        {
            demo_text(24, 646, $"{ruins.mesh.pieces} pieces. The cut faces are gold: the inside has a material of its own. {fps} fps", c_white, 22);
            demo_text(24, 678, state == 1 ? "Click: put it together again    R: again    arrows: around" : "Click: throw a ball    R: again    arrows: around", #ffe9cc, 22);
        }
        else
        {
            demo_text(24, 646, $"{array_length(items)} pieces. The last break took {string_format(cut_ms, 0, 1)} ms. {fps} fps", c_white, 22);
            demo_text(24, 678, "Hold and draw a line: cut    Click: a ball falls there. Pieces break again and again    R: again", #ffe9cc, 22);
        }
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
        if (what == "vase")
        {
            ruins.destroy();
            ruins = undefined;
        }
        else
        {
            for (var _i = array_length(items) - 1; _i >= 0; _i--) remove_item(_i);
            jolt_destroy_all();
        }
        world = undefined;
        stage.puffs = [];
        stage.sparks = [];
    };
    static clean = function()
    {
        close();
        for (var _i = 0; _i < array_length(fixed); _i++) vertex_delete_buffer(fixed[_i][0]);
        vertex_delete_buffer(ball);
        if (shell != -1) vertex_delete_buffer(shell);
        stage.destroy();
        buffer_delete(places);
    };
    build();
}
