// The sword: draw a line with the mouse, and everything under it is cut, again and again

/// A model of one of the fruits, around 0, 0, 0
function sword_fruit(_kind)
{
    var _outline = [], _n = demo_small() ? 20 : 32, _r = _kind == Look.Orange ? 0.85 : 0.95;
    for (var _i = 0; _i <= _n; _i++) array_push(_outline, _i == 0 || _i == _n ? 0 : dsin(_i * 180 / _n), -dcos(_i * 180 / _n));
    var _m = fracture_model_create_lathe(_outline, _n * 2);
    if (_kind == Look.Melon) fracture_model_transform(_m, matrix_build(0, 0, 0, 0, 0, 0, 1.5, 1.12, 1.12));
    else fracture_model_transform(_m, matrix_build(0, 0, 0, 0, 0, 0, _r, _r, _r));
    if (_kind == Look.Coconut)
    {
        // the hollow: a second, smaller ball with its sides turned in
        var _size = fracture_model_get_size(_m, FracturePart.All), _b = buffer_create(_size * 2, buffer_fixed, 1), _in = fracture_model_copy(_m);
        fracture_model_write(_m, FracturePart.All, 0, 0, 0, _b, 0);
        fracture_model_transform(_in, matrix_build(0, 0, 0, 0, 0, 0, 0.66, 0.66, 0.66));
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
    }
    fracture_model_set_inside(_m, c_black, 1);
    return _m;
}

/// _thrown: the film of fruit in the air
function DemoSwordPage(_auto = false, _thrown = false) constructor
{
    title = "The sword";
    auto = _auto;
    thrown = _thrown;
    time = 0;
    turn = 0;
    slow = 0;
    cut_ms = 0;
    cuts = 0;
    opened = current_time;
    speed = [];
    stage = new DemoStage(9);
    stage.fov = 31;
    stage.sun = [0.55, 0.62, -0.62];
    stage.eye = [0, -12.5, 7.4];
    stage.to = [0, -0.4, 0.55];
    items = [];      // { model, center, body, shape, mesh, kind, size, age }
    trail = [];
    from = undefined;
    flash = 0;
    line = [0, 0, 0, 0];
    #macro SWORD_MOST 260
    places = buffer_create((SWORD_MOST + 1) * 64, buffer_fixed, 4);
    var _m = fracture_model_create_box(40, 26, 0.6);
    table = fracture_model_to_vbuff(_m);
    fracture_model_destroy(_m);
    _m = fracture_model_create_lathe([0, -1, 260, -1, 260, 0, 0, 0], 48);
    ground = fracture_model_to_vbuff(_m);
    fracture_model_destroy(_m);

    static build = function()
    {
        random_set_seed(3);
        world = jolt_world_create_def({ gravity_z: -9.81, max_bodies: 1024, max_contacts: 10000 });
        var _table = jolt_body_create(world, jolt_shape_create_box(40, 26, 0.6, -1), JoltBody.Static, 0, 0, -0.3, 0, 0, 0);
        jolt_body_set(_table, JoltBodyParam.Friction, 0.8);
        time = 0;
        cuts = 0;
        slots = array_create(SWORD_MOST, false);
        var _list = [[Look.Melon, -3.1, 0.2, 1.13, 24], [Look.Orange, -0.35, -0.7, 0.86, 0], [Look.Coconut, 1.75, 0.6, 0.96, 0], [Look.Melon, 4.6, 0.9, 1.13, -52], [Look.Orange, 3.1, -1.7, 0.86, 0], [Look.Orange, 0.3, 1.9, 0.86, 0], [Look.Coconut, -5.6, -1.1, 0.96, 0]];
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _l = _list[_i];
            add_item(sword_fruit(_l[0]), _l[0], [_l[1], _l[2], _l[3]], [_l[0] == Look.Orange ? 30 : 0, _l[0] == Look.Coconut ? 60 : 0, _l[4]], [0, 0, 0], [0, 0, 0]);
        }
// the film: seconds, a place in the world, the angle of the line in the picture, and half its length
        events = [[0.8, -3.1, 0.2, 1.1, 84, 0.24], [2.2, 1.75, 0.6, 1.0, 97, 0.22], [3.2, -0.35, -0.7, 0.9, 100, 0.2], [4.2, 4.6, 0.9, 1.1, 78, 0.24], [5.4, -5.6, -1.1, 1.0, 92, 0.2], [6.3, 3.1, -1.7, 0.9, 82, 0.2],
            [7.5, 0, 0, 0.8, 4, 0.75], [8.7, -3.3, -0.2, 0.7, 40, 0.3], [9.2, 3.4, -0.4, 0.7, 140, 0.34], [9.7, 0, -0.4, 0.8, 70, 0.3], [10.2, 0, -0.5, 0.6, 172, 0.75]];
        throws = [];
        if (thrown)
        {
            while (array_length(items) > 0) remove_item(0);
            // the film of fruit in the air: seconds, fruit, x, how fast up and to the side. Then the cuts: the fruit that is nearest to x, and an angle
            throws = [[0, Look.Melon, -2.6, 10.2, 1.0], [0, Look.Orange, 1.6, 10.9, 0.3], [1.5, Look.Coconut, 3.2, 10.7, -0.9], [1.7, Look.Orange, -3.4, 11.0, 0.8], [1.8, Look.Melon, 0.4, 11.0, 0.2], [3.5, Look.Melon, 3.4, 10.9, -1.0], [3.6, Look.Coconut, -3.0, 11.0, 0.6], [3.7, Look.Orange, 0, 11.6, 0.3], [3.9, Look.Orange, -4.6, 10.3, 0.8], [4.0, Look.Orange, 4.6, 10.5, -0.3]];
            events = [];
            air = [[0.72, -2, 62, 0.30], [0.92, 2, 128, 0.26], [1.10, -2, 8, 0.34], [1.28, 1.5, 24, 0.5], [2.35, 2.8, 70, 0.26], [2.55, 0.5, 118, 0.3], [2.70, -3, 52, 0.28], [2.90, 0, 6, 0.75], [4.35, 3, 105, 0.3], [4.50, -2.6, 64, 0.3], [4.65, 0, 90, 0.28], [4.80, 0, 176, 0.8], [5.0, -3.5, 30, 0.5], [5.15, 3, 150, 0.5]];
            repeat (38) step(1 / 60); // it begins with fruit in the air
            turn = 0;
        }
    };
    /// A model that lies around `_at`, with these angles. The model stays where it was made: only its body moves
    static add_item = function(_model, _kind, _at, _angles, _v, _turn, _from = undefined)
    {
        var _slot = 0, _info = fracture_model_get_info(_model);
        while (_slot < SWORD_MOST && slots[_slot]) _slot++;
        if (_slot >= SWORD_MOST || _info.volume < 0.0004)
        {
            fracture_model_destroy(_model);
            return undefined;
        }
        var _c = _info.center, _shape = demo_hull(_model, _c, 48);
        if (_shape <= 0)
        {
            fracture_model_destroy(_model);
            return undefined;
        }
        slots[_slot] = true;
        var _b = jolt_body_create_def(world, { shape: _shape, x: _at[0], y: _at[1], z: _at[2], rx: _angles[0], ry: _angles[1], rz: _angles[2], slot: _slot, friction: 0.45, bounce: 0.1 });
        jolt_body_set_velocity(_b, _v[0], _v[1], _v[2]);
        jolt_body_set_turn(_b, _turn[0], _turn[1], _turn[2]);
        var _w = _info.bounds, _size = point_distance_3d(_w[0], _w[1], _w[2], _w[3], _w[4], _w[5]) / 2;
        array_push(items, { model: _model, center: _c, body: _b, shape: _shape, mesh: fracture_model_to_vbuff(_model, FracturePart.All, _c[0], _c[1], _c[2]), kind: _kind, size: _size, slot: _slot });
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

    /// The sword goes along a line of the picture (0 to 1): the plane through the eye and that line
    static swing = function(_x1, _y1, _x2, _y2)
    {
        if (point_distance(_x1 * DEMO_W, _y1 * DEMO_H, _x2 * DEMO_W, _y2 * DEMO_H) < 24) return;
        var _a = stage.ray(_x1, _y1), _b = stage.ray(_x2, _y2), _e = stage.eye;
        var _n = [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]], _l = point_distance_3d(0, 0, 0, _n[0], _n[1], _n[2]);
        _n = [_n[0] / _l, _n[1] / _l, _n[2] / _l];
        line = [_x1, _y1, _x2, _y2];
        flash = 1;
        var _began = get_timer(), _any = false;
        for (var _i = array_length(items) - 1; _i >= 0; _i--)
        {
            var _t = items[_i], _p = jolt_body_get_transform(_t.body), _far = (_p.x - _e[0]) * _n[0] + (_p.y - _e[1]) * _n[1] + (_p.z - _e[2]) * _n[2];
            if (abs(_far) > _t.size) continue;
            // is it between the ends of the line?
            var _s = stage.project(_p.x, _p.y, _p.z), _r = _t.size / (dtan(stage.fov / 2) * _s[2]) / 2 * DEMO_H, _lx = (_x2 - _x1) * DEMO_W, _ly = (_y2 - _y1) * DEMO_H, _ll = _lx * _lx + _ly * _ly;
            var _along = ((_s[0] - _x1) * DEMO_W * _lx + (_s[1] - _y1) * DEMO_H * _ly) / sqrt(_ll);
            if (_along < -_r * 0.5 || _along > sqrt(_ll) + _r * 0.5) continue;
            // the plane as the model sees it
            var _o = demo_array(jolt_body_to_local(_t.body, _p.x - _n[0] * _far, _p.y - _n[1] * _far, _p.z - _n[2] * _far)), _q = demo_array(jolt_body_to_local(_t.body, _p.x - _n[0] * _far + _n[0], _p.y - _n[1] * _far + _n[1], _p.z - _n[2] * _far + _n[2]));
            var _c = _t.center, _halves = fracture_model_slice(_t.model, _o[0] + _c[0], _o[1] + _c[1], _o[2] + _c[2], _q[0] - _o[0], _q[1] - _o[1], _q[2] - _o[2]);
            if (array_length(_halves) < 2 || _halves[0] == 0 || _halves[1] == 0)
            {
                fracture_models_destroy(_halves);
                continue;
            }
            _any = true;
            var _v = demo_array(jolt_body_get_velocity(_t.body));
            for (var _h = 0; _h < 2; _h++)
            {
                var _parts = fracture_model_separate(_halves[_h]), _push = (_h == 0 ? 1 : -1) * 1.5;
                fracture_model_destroy(_halves[_h]);
                for (var _k = 0; _k < array_length(_parts); _k++)
                {
                    var _m = fracture_model_get_info(_parts[_k]).center, _at = demo_array(jolt_body_to_world(_t.body, _m[0] - _c[0], _m[1] - _c[1], _m[2] - _c[2]));
                    add_item(_parts[_k], _t.kind, _at, [_p.rx, _p.ry, _p.rz], [_v[0] + _n[0] * _push, _v[1] + _n[1] * _push - 0.15, _v[2] + max(0, _n[2] * _push) + 0.8], [_n[1] * -_push * 34, _n[0] * _push * 34, 0]);
                }
            }
            if (_t.kind != Look.Coconut) repeat (5) stage.puff(_p.x + random_range(-0.4, 0.4), _p.y - 0.5, _p.z + random_range(-0.2, 0.6), 0.22, random_range(-2, 2), -1, random_range(0.5, 2.5), _t.kind == Look.Melon ? #ff6a5a : #ffb347);
            remove_item(_i);
        }
        if (!_any) return;
        cuts++;
        cut_ms = (get_timer() - _began) / 1000;
        slow = 0.7;
    };

    static step = function(_seconds)
    {
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds);
        turn += _dt;
        flash = max(0, flash - _dt * 3.2);
        slow = max(0, slow - _dt);
        if (thrown)
        {
            while (array_length(throws) > 0 && time >= throws[0][0])
            {
                var _f = throws[0];
                array_delete(throws, 0, 1);
                throw_one(_f[1], _f[2], _f[3], _f[4]);
            }
            while (array_length(air) > 0 && time >= air[0][0])
            {
                var _e = air[0], _near = undefined, _best = 999;
                array_delete(air, 0, 1);
                for (var _i = 0; _i < array_length(items); _i++)
                {
                    var _p = jolt_body_get_transform(items[_i].body), _l = abs(_p.x - _e[1]) - items[_i].size;
                    if (_p.z < 2.6 || _l >= _best) continue;
                    _best = _l;
                    _near = _p;
                }
                if (_near == undefined) continue;
                var _p = stage.project(_near.x, _near.y, _near.z), _dx = dcos(_e[2]) * _e[3] * DEMO_H / DEMO_W, _dy = -dsin(_e[2]) * _e[3];
                swing(_p[0] - _dx, _p[1] - _dy, _p[0] + _dx, _p[1] + _dy);
            }
        }
        else if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && turn >= events[0][0])
            {
                var _e = events[0];
                array_delete(events, 0, 1);
                var _p = stage.project(_e[1], _e[2], _e[3]), _dx = dcos(_e[4]) * _e[5] * DEMO_H / DEMO_W, _dy = -dsin(_e[4]) * _e[5];
                swing(_p[0] - _dx, _p[1] - _dy, _p[0] + _dx, _p[1] + _dy);
            }
        }
        else
        {
            var _x = device_mouse_x_to_gui(0) / DEMO_W, _y = device_mouse_y_to_gui(0) / DEMO_H;
            if (mouse_check_button_pressed(mb_left) && _y > 0.09) from = [_x, _y];
            if (mouse_check_button_released(mb_left) && from != undefined)
            {
                swing(from[0], from[1], _x, _y);
                from = undefined;
            }
            if (keyboard_check_pressed(ord("R"))) again();
            if (keyboard_check_pressed(ord("T"))) throw_fruit();
        }
        _dt *= slow > 0 ? 0.45 : 1;
        time += _dt;
        jolt_world_update(world, _dt);
        jolt_world_write_matrices(world, places, 0, 0, true);
        for (var _i = array_length(items) - 1; _i >= 0; _i--) if (buffer_peek(places, items[_i].slot * 64 + 56, buffer_f32) < -8) remove_item(_i);
        stage.step_dust(_dt);
        if (thrown)
        {
            stage.eye = [-1.2 + turn * 0.22, -14.5, 3.0 + turn * 0.05];
            stage.to = [0, 0, 5.0 - turn * 0.10];
            stage.fov = 37;
        }
        else if (auto)
        {
            stage.eye = [1.6 - turn * 0.24, -13.2 + turn * 0.13, 7 + turn * 0.12];
        }
    };
    /// New fruit from below the picture into the air
    static throw_one = function(_kind, _x, _up, _side)
    {
        return add_item(sword_fruit(_kind), _kind, [_x, -0.4 + random_range(-0.5, 0.5), 1.3], [random_range(-30, 30), random_range(-30, 30), random_range(-40, 40)], [_side, 0, _up], [random_range(-90, 90), random_range(-60, 60), random_range(-90, 90)]);
    };
    static throw_fruit = function()
    {
        repeat (3) throw_one(choose(Look.Melon, Look.Orange, Look.Coconut), random_range(-4, 4), random_range(10.5, 12.5), random_range(-0.6, 0.6));
    };
    static draw_all = function()
    {
        stage.draw_one(ground, matrix_build(0, 0, -7, 0, 0, 0, 1, 1, 1), Look.Ground);
        stage.draw_one(table, matrix_build(0, 0, -0.3, 0, 0, 0, 1, 1, 1), Look.Wood);
        for (var _i = 0; _i < array_length(items); _i++)
        {
            var _t = items[_i];
            stage.draw_one(_t.mesh, jolt_matrix(places, _t.slot), _t.kind, _t.center[0], _t.center[1], _t.center[2]);
        }
    };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), 0, 0, thrown ? 4 : 1);
        // the blade
        var _w = surface_get_width(application_surface), _h = surface_get_height(application_surface), _l = from != undefined ? [from[0], from[1], device_mouse_x_to_gui(0) / DEMO_W, device_mouse_y_to_gui(0) / DEMO_H] : line, _s = from != undefined ? 0.5 : flash;
        if (_s <= 0) return;
        camera_apply(view_get_camera(0));
        var _old = [matrix_get(matrix_view), matrix_get(matrix_projection)];
        matrix_set(matrix_view, matrix_build_lookat(_w / 2, _h / 2, -100, _w / 2, _h / 2, 0, 0, 1, 0));
        matrix_set(matrix_projection, matrix_build_projection_ortho(_w, _h, 1, 200));
        var _d = point_direction(_l[0] * _w, _l[1] * _h, _l[2] * _w, _l[3] * _h) + 90, _k = _s * _h / 160;
        for (var _i = 0; _i < 2; _i++)
        {
            var _t = _k * (_i == 0 ? 2.2 : 0.8), _c = _i == 0 ? #ffdca0 : c_white, _x = (_l[0] + _l[2]) / 2 * _w, _y = (_l[1] + _l[3]) / 2 * _h;
            draw_set_alpha(_i == 0 ? 0.35 : 0.95);
            draw_triangle_color(_l[0] * _w, _l[1] * _h, _x + lengthdir_x(_t, _d), _y + lengthdir_y(_t, _d), _x - lengthdir_x(_t, _d), _y - lengthdir_y(_t, _d), _c, _c, _c, false);
            draw_triangle_color(_l[2] * _w, _l[3] * _h, _x + lengthdir_x(_t, _d), _y + lengthdir_y(_t, _d), _x - lengthdir_x(_t, _d), _y - lengthdir_y(_t, _d), _c, _c, _c, false);
        }
        draw_set_alpha(1);
        matrix_set(matrix_view, _old[0]);
        matrix_set(matrix_projection, _old[1]);
    };
    static draw = function()
    {
        demo_strip();
        demo_text(24, 646, $"{array_length(items)} pieces after {cuts} cuts. The last one took {string_format(cut_ms, 0, 1)} ms. {fps} fps", c_white, 22);
        demo_text(24, 678, "Hold the button and draw a line: cut    T: throw fruit into the air    R: new fruit", #ffe9cc, 22);
        if (demo_button(DEMO_W - 150, 8, 138, 50, "Again")) again();
        if (demo_button(DEMO_W - 300, 8, 138, 50, "Throw")) throw_fruit();
    };
    static again = function()
    {
        close();
        build();
    };
    static close = function()
    {
        if (world == undefined) return;
        for (var _i = array_length(items) - 1; _i >= 0; _i--) remove_item(_i);
        jolt_destroy_all();
        world = undefined;
    };
    static clean = function()
    {
        close();
        vertex_delete_buffer(table);
        vertex_delete_buffer(ground);
        stage.destroy();
        buffer_delete(places);
    };
    build();
}
