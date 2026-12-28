// The temple: everything is broken before the first ball flies, and stands on what FractureLinks says still holds it

/// A beam with a moulding: the outline [y, z...], closed, goes along x. Its ends are cut slanted, so that beams meet at a corner
function temple_beam(_outline, _half, _slant)
{
    static _corners = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
    var _n = array_length(_outline) div 2, _b = buffer_create((_n * 6 + (_n - 2) * 6) * 36, buffer_fixed, 1);
    for (var _i = 0; _i < _n; _i++)
    {
        var _j = (_i + 1) mod _n, _y = [_outline[_i * 2], _outline[_j * 2]], _z = [_outline[_i * 2 + 1], _outline[_j * 2 + 1]], _l = point_distance(_y[0], _z[0], _y[1], _z[1]);
        for (var _k = 0; _k < 12; _k += 2)
        {
            var _e = _corners[_k], _s = _corners[_k + 1] * 2 - 1;
            __fracture_corner(_b, _s * (_half + _y[_e] * _slant), _y[_e], _z[_e], 0, (_z[1] - _z[0]) / _l, -(_y[1] - _y[0]) / _l, c_white, 0, 0);
        }
    }
    for (var _s = -1; _s <= 1; _s += 2) for (var _i = 1; _i < _n - 1; _i++)
    {
        var _t = _s > 0 ? [0, _i, _i + 1] : [0, _i + 1, _i];
        for (var _k = 0; _k < 3; _k++) __fracture_corner(_b, _s * (_half + _outline[_t[_k] * 2] * _slant), _outline[_t[_k] * 2], _outline[_t[_k] * 2 + 1], _s, 0, 0, c_white, 0, 0);
    }
    var _m = fracture_model_from_buffer(_b);
    buffer_delete(_b);
    return _m;
}

/// auto: a film. Every frame is a 60th of a second, and the balls fly by themselves
function DemoTemplePage(_auto = false) constructor
{
    title = "The temple";
    auto = _auto;
    time = 0;
    turn = 0;
    updates = 0;
    slow = 0;
    ms = 0;
    cut_ms = 0;
    stage = new DemoStage(17);
    opened = current_time;
    speed = [];
    yaw = 235;
    high = 6;
    #macro TEMPLE_PIECES 1024
    #macro TEMPLE_CHUNKS 128
    #macro TEMPLE_BALLS 16
    places = buffer_create((TEMPLE_PIECES + TEMPLE_CHUNKS + TEMPLE_BALLS) * 64, buffer_fixed, 4);
    looks = buffer_create(TEMPLE_PIECES * 16, buffer_fixed, 4);

    spare = buffer_create(64, buffer_fixed, 4);

    // the ground and the steps never break
    static_parts = [];
    var _m = fracture_model_create_lathe([0, -1, 260, -1, 260, 0, 0, 0], 48);
    array_push(static_parts, [fracture_model_to_vbuff(_m), Look.Ground]);
    fracture_model_destroy(_m);
    _m = fracture_model_create_lathe([0, -0.5, 11.4, -0.5, 11.4, 0.33, 11.32, 0.37, 10.6, 0.37, 10.6, 0.71, 10.52, 0.75, 9.8, 0.75, 9.8, 1.06, 9.72, 1.1, 0, 1.1], 96, c_white, 20);
    array_push(static_parts, [fracture_model_to_vbuff(_m), Look.Marble]);
    fracture_model_destroy(_m);

    static build = function()
    {
        random_set_seed(5);
        world = jolt_world_create_def({ gravity_z: -9.81, max_bodies: 4096, max_contacts: 30000 });
        var _ground = jolt_body_create(world, jolt_shape_create_box(400, 400, 2, -1), JoltBody.Static, 0, 0, -1, 0, 0, 0);
        jolt_body_set(_ground, JoltBodyParam.Friction, 0.8);
        for (var _i = 0; _i < 3; _i++) jolt_body_create(world, jolt_shape_create_cylinder(11.4 - _i * 0.8, 0.37 * (_i + 1), 2), JoltBody.Static, 0, 0, 0.185 * (_i + 1), 0, 0, 0);
        models = [];
        objects = []; // each: { first, count, links, kind, x, y, broken }
        var _began = get_timer();

        // ten columns with grooves
        var _groove = function(_a, _z) { return _z > 0.62 && _z < 6.0 ? 1 - 0.075 * abs(dsin(_a * 9)) : 1; };
        var _column = fracture_model_create_lathe([0, 0, 0.92, 0, 0.92, 0.2, 0.86, 0.27, 0.80, 0.3, 0.84, 0.36, 0.84, 0.46, 0.76, 0.54, 0.70, 0.6, 0.70, 0.64, 0.68, 2.4, 0.63, 4.2, 0.57, 5.98, 0.57, 6.02, 0.62, 6.1, 0.60, 6.16, 0.70, 6.3, 0.88, 6.5, 0.9, 6.52, 0.9, 6.8, 0, 6.8], 90, c_white, 35, _groove);
        fracture_model_set_inside(_column, c_black, 1);
        for (var _i = 0; _i < 10; _i++)
        {
            _m = fracture_model_copy(_column);
            fracture_model_transform(_m, matrix_build(dcos(_i * 36) * 8.2, dsin(_i * 36) * 8.2, 1.1, 0, 0, _i * 36, 1, 1, 1));
            add_object(_m, fracture_model_break(_m, { count: demo_small() ? 28 : 44, seed: _i + 1 }), Look.Marble, 1.5);
            fracture_model_destroy(_m);
        }
        fracture_model_destroy(_column);
        // ten beams on them
        var _half = 8.2 * dcos(18), _beam = temple_beam([0.62, 0, 0.62, 0.5, 0.70, 0.54, 0.70, 0.62, 0.64, 0.66, 0.64, 1.2, 0.86, 1.36, 0.98, 1.40, 0.98, 1.62, 0.6, 1.7, -0.62, 1.7, -0.62, 0], 8.2 * dsin(18), dtan(18));
        fracture_model_set_inside(_beam, c_black, 1);
        for (var _i = 0; _i < 10; _i++)
        {
            _m = fracture_model_copy(_beam);
            var _a = _i * 36 + 18;
            // the beam's y looks outwards
            fracture_model_transform(_m, [-dsin(_a), dcos(_a), 0, 0, dcos(_a), dsin(_a), 0, 0, 0, 0, 1, 0, dcos(_a) * _half, dsin(_a) * _half, 7.9, 1]);
            add_object(_m, fracture_model_break(_m, { count: demo_small() ? 14 : 22, seed: _i + 50 }), Look.Marble, 100);
            fracture_model_destroy(_m);
        }
        fracture_model_destroy(_beam);
        // the pedestal and the urn
        _m = fracture_model_create_lathe([0, 0, 1.25, 0, 1.25, 0.25, 1.1, 0.35, 1.0, 0.4, 1.0, 1.5, 1.1, 1.58, 1.2, 1.62, 1.2, 1.8, 0, 1.8], 64);
        fracture_model_transform(_m, matrix_build(0, 0, 1.1, 0, 0, 0, 1, 1, 1));
        fracture_model_set_inside(_m, c_black, 1);
        add_object(_m, fracture_model_break(_m, { count: 26, seed: 90 }), Look.Marble, 1.6);
        fracture_model_destroy(_m);
        _m = fracture_model_create_lathe([0, 0, 0.50, 0, 0.52, 0.06, 0.40, 0.16, 0.42, 0.26, 0.72, 0.62, 0.98, 1.1, 1.08, 1.6, 1.0, 2.05, 0.76, 2.36, 0.52, 2.52, 0.46, 2.66, 0.50, 2.86, 0.66, 3.0, 0.60, 3.04, 0.42, 2.86, 0.39, 2.66, 0.45, 2.48, 0.70, 2.30, 0.93, 2.02, 1.0, 1.6, 0.90, 1.12, 0.64, 0.66, 0.3, 0.30, 0, 0.26], 72, c_white, 60);
        fracture_model_set_inside(_m, c_black, 1);
        urn = array_length(objects);
        add_object(_m, fracture_model_break(_m, { count: demo_small() ? 50 : 90, seed: 7 }), Look.Clay, -100, 2.9);
        fracture_model_destroy(_m);

        mesh = new FractureMesh(models, 32);
        break_ms = (get_timer() - _began) / 1000;
        var _n = mesh.pieces;
        shapes = array_create(_n, -1);
        body = array_create(_n, -1);
        chunk_of = array_create(_n, -1);
        for (var _i = 0; _i < array_length(objects); _i++) for (var _k = 0; _k < objects[_i].count; _k++)
        {
            var _p = objects[_i].first + _k, _c = mesh.centers[_p];
            shapes[_p] = demo_hull(models[_p], _c);
            buffer_poke(looks, _p * 16, buffer_f32, _c[0]);
            buffer_poke(looks, _p * 16 + 4, buffer_f32, _c[1]);
            buffer_poke(looks, _p * 16 + 8, buffer_f32, _c[2]);
            buffer_poke(looks, _p * 16 + 12, buffer_f32, objects[_i].kind);
            mesh.centers[_p][2] += objects[_i].lift;
            if (shapes[_p] <= 0) continue;
            jolt_shape_set(shapes[_p], JoltShapeParam.Density, objects[_i].kind == Look.Clay ? 1400 : 2300);
            body[_p] = jolt_body_create_def(world, { shape: shapes[_p], type: JoltBody.Static, x: _c[0], y: _c[1], z: mesh.centers[_p][2], slot: _p, friction: 0.7 });
        }
        fracture_models_destroy(models);
        chunks = array_create(TEMPLE_CHUNKS, undefined);
        // iron balls, switched off until they fly
        ball_shape = jolt_shape_create_sphere(0.55);
        jolt_shape_set(ball_shape, JoltShapeParam.Density, 7000);
        balls = [];
        for (var _i = 0; _i < TEMPLE_BALLS; _i++)
        {
            var _b = jolt_body_create_def(world, { shape: ball_shape, z: -60, slot: TEMPLE_PIECES + TEMPLE_CHUNKS + _i, bullet: true, friction: 0.5 });
            jolt_body_set(_b, JoltBodyParam.Enabled, 0);
            array_push(balls, _b);
        }
        next_ball = 0;
        fired = 0;
        jolt_world_optimize(world);
        jolt_world_write_matrices(world, places, 0, 0, true);
        buffer_fill(places, 0, buffer_f32, 0, TEMPLE_PIECES * 64); // whole objects are drawn whole, without their pieces
        time = 0;
        events = [[0.9, -1, 0], [1.9, 6, 4.2], [2.9, 7, 3.4], [3.7, 8, 4.6], [4.3, 5, 3.2], [5.3, 1, 4.4], [5.7, 2, 3.6], [6.1, 0, 4.4], [6.5, 9, 3.4], [6.8, 4, 4.4], [7.1, 3, 4.0]]; // seconds, column (-1: the urn), height
    };
    /// Pieces of one break. anchor: the height up to which they stand firmly. lift: how much higher than the model they stand
    static add_object = function(_model, _models, _kind, _anchor, _lift = 0)
    {
        var _o = { first: array_length(models), count: array_length(_models), links: new FractureLinks(_models, 0.003), kind: _kind, lift: _lift, x: 0, y: 0, whole: fracture_model_to_vbuff(_model) };
        if (_kind == Look.Clay) _o.links.anchor(-9, -9, -9, 9, 9, 0.3);
        else _o.links.anchor(-99, -99, -9, 99, 99, _anchor);
        for (var _i = 0; _i < _o.count; _i++)
        {
            _o.links.centers[_i][2] += _lift;
            _o.x += _o.links.centers[_i][0] / _o.count;
            _o.y += _o.links.centers[_i][1] / _o.count;
        }
        models = array_concat(models, _models);
        array_push(objects, _o);
    };

    static add_ball = function(_x, _y, _z, _to_x, _to_y, _to_z, _speed)
    {
        var _b = balls[next_ball], _l = point_distance_3d(_x, _y, _z, _to_x, _to_y, _to_z);
        next_ball = (next_ball + 1) mod TEMPLE_BALLS;
        fired++;
        jolt_body_set(_b, JoltBodyParam.Enabled, 1);
        jolt_body_set_position(_b, _x, _y, _z);
        jolt_body_set_velocity(_b, (_to_x - _x) / _l * _speed, (_to_y - _y) / _l * _speed, (_to_z - _z) / _l * _speed + 9.81 * _l / _speed / 2);
    };

    /// The first hit: from now on its pieces are drawn
    static show_pieces = function(_o)
    {
        if (_o.whole == -1) return;
        vertex_delete_buffer(_o.whole);
        _o.whole = -1;
        for (var _p = _o.first; _p < _o.first + _o.count; _p++)
        {
            for (var _k = 0; _k < 4; _k++) buffer_poke(places, _p * 64 + _k * 20, buffer_f32, 1);
            for (var _k = 0; _k < 3; _k++) buffer_poke(places, _p * 64 + 48 + _k * 4, buffer_f32, mesh.centers[_p][_k]);
        }
    };
    /// A piece that nothing holds any more gets a moving body
    static let_go = function(_p, _vx, _vy, _vz)
    {
        if (body[_p] <= 0) return;
        jolt_body_destroy(body[_p]);
        var _c = mesh.centers[_p];
        body[_p] = jolt_body_create_def(world, { shape: shapes[_p], x: _c[0], y: _c[1], z: _c[2], slot: _p, friction: 0.7, bounce: 0.05 });
        jolt_body_set_velocity(body[_p], _vx, _vy, _vz);
        jolt_body_set_turn(body[_p], random_range(-90, 90), random_range(-90, 90), random_range(-90, 90));
    };
    /// Pieces that fall together are one body until it hits something
    static make_chunk = function(_o, _group)
    {
        var _free = 0;
        while (_free < TEMPLE_CHUNKS && chunks[_free] != undefined) _free++;
        if (_free >= TEMPLE_CHUNKS || array_length(_group) < 2)
        {
            for (var _i = 0; _i < array_length(_group); _i++) let_go(_o.first + _group[_i], 0, 0, 0);
            return;
        }
        var _x = 0, _y = 0, _z = 0, _w = 0;
        for (var _i = 0; _i < array_length(_group); _i++)
        {
            var _p = _o.first + _group[_i], _v = mesh.volumes[_p], _c = mesh.centers[_p];
            _x += _c[0] * _v;
            _y += _c[1] * _v;
            _z += _c[2] * _v;
            _w += _v;
        }
        _x /= _w;
        _y /= _w;
        _z /= _w;
        var _shape = jolt_shape_create_compound(), _list = [];
        for (var _i = 0; _i < array_length(_group); _i++)
        {
            var _p = _o.first + _group[_i], _c = mesh.centers[_p];
            if (body[_p] <= 0) continue;
            jolt_body_destroy(body[_p]);
            body[_p] = -1;
            jolt_shape_compound_add(_shape, shapes[_p], _c[0] - _x, _c[1] - _y, _c[2] - _z, 0, 0, 0, _i);
            array_push(_list, [_p, _c[0] - _x, _c[1] - _y, _c[2] - _z]);
        }
        var _b = jolt_body_create_def(world, { shape: _shape, x: _x, y: _y, z: _z, slot: TEMPLE_PIECES + _free, friction: 0.7 });
        jolt_body_set_turn(_b, random_range(-14, 14), random_range(-14, 14), 0);
        chunks[_free] = { body: _b, list: _list, shape: _shape, vz: 0, v: [0, 0, 0], age: 0, size: _w, object: _o, made: updates };
    };
    static split_chunk = function(_i)
    {
        var _k = chunks[_i], _t = jolt_body_get_transform(_k.body);
        for (var _n = 0; _n < array_length(_k.list); _n++)
        {
            var _l = _k.list[_n], _p = _l[0], _at = demo_array(jolt_body_to_world(_k.body, _l[1], _l[2], _l[3])), _v = demo_array(jolt_body_get_point_velocity(_k.body, _at[0], _at[1], _at[2]));
            body[_p] = jolt_body_create_def(world, { shape: shapes[_p], x: _at[0], y: _at[1], z: _at[2], rx: _t.rx, ry: _t.ry, rz: _t.rz, slot: _p, friction: 0.7, bounce: 0.05 });
            jolt_body_set_velocity(body[_p], _v[0] * 0.8 + random_range(-0.6, 0.6), _v[1] * 0.8 + random_range(-0.6, 0.6), _v[2] * 0.6 + random(0.8));
            if (_n mod 3 == 0) stage.puff(_at[0], _at[1], _at[2], 1.1, random_range(-2, 2), random_range(-2, 2), random_range(0, 1.5));
        }
        jolt_body_destroy(_k.body);
        jolt_shape_destroy(_k.shape);
        chunks[_i] = undefined;
    };

    /// Damage in the world: a ball, or something heavy that fell
    static damage = function(_x, _y, _z, _radius, _vx, _vy, _vz, _not = undefined)
    {
        var _any = false;
        for (var _i = 0; _i < array_length(objects); _i++)
        {
            var _o = objects[_i];
            if (_o == _not || point_distance(_x, _y, _o.x, _o.y) > 4.5) continue;
            var _began = get_timer(), _hit = _o.links.hit(_x, _y, _z, _o.kind == Look.Clay ? _radius * 1.7 : _radius), _n = array_length(_hit.loose);
            if (_n == 0) continue;
            _any = true;
            show_pieces(_o);
            for (var _k = 0; _k < _n; _k++)
            {
                var _c = _o.links.centers[_hit.loose[_k]], _s = 0.34 * random_range(0.5, 1.2);
                let_go(_o.first + _hit.loose[_k], _vx * _s + (_c[0] - _x) * 3, _vy * _s + (_c[1] - _y) * 3, _vz * _s + (_c[2] - _z) * 3 + 1);
                stage.puff(_c[0], _c[1], _c[2], _o.kind == Look.Clay ? 0.45 : 0.9, _vx * 0.12 + random_range(-2, 2), _vy * 0.12 + random_range(-2, 2), random_range(-0.5, 2), _o.kind == Look.Clay ? #b8714a : #e9dcc6);
            }
            for (var _k = 0; _k < array_length(_hit.groups); _k++) make_chunk(_o, _hit.groups[_k]);
            cut_ms = (get_timer() - _began) / 1000;
            if (_i < 10) carry(_i);
            if (_i == 20) drop_urn();
        }
        return _any;
    };
    /// A beam needs both of its columns
    static carry = function(_column)
    {
        var _o = objects[_column], _top = 0, _held = 0;
        for (var _k = 0; _k < _o.count; _k++) if (_o.links.centers[_k][2] > 7.0)
        {
            _top++;
            _held += _o.links.held[_k];
        }
        if (_held > _top * 0.5) return;
        drop(objects[10 + _column]);
        drop(objects[10 + (_column + 9) mod 10]);
    };
    /// Everything of it that is still held falls as one
    static drop = function(_o)
    {
        for (var _k = 0; _k < _o.count; _k++) _o.links.anchored[_k] = false;
        var _groups = _o.links.fall();
        show_pieces(_o);
        for (var _k = 0; _k < array_length(_groups); _k++) make_chunk(_o, _groups[_k]);
    };
    static drop_urn = function() { drop(objects[urn]); };

    static step = function(_seconds)
    {
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds);
        slow = max(0, slow - _dt);
        var _speed = slow > 0 ? 0.3 : 1;
        turn += _dt;
        if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && time >= events[0][0])
            {
                var _e = events[0], _r = stage.ray(0.5, 0.5);
                array_delete(events, 0, 1);
                var _tx = _e[1] < 0 ? 0 : dcos(_e[1] * 36) * 8.2, _ty = _e[1] < 0 ? 0 : dsin(_e[1] * 36) * 8.2, _tz = _e[1] < 0 ? 4.4 : _e[2];
                var _side = _e[1] < 0 ? 0 : (_e[1] & 1 ? 3 : -3); // from the left and from the right
                add_ball(stage.eye[0] + _r[0] * 2 + _r[1] * _side, stage.eye[1] + _r[1] * 2 - _r[0] * _side, stage.eye[2] - 0.8, _tx, _ty, _tz, 44);
            }
        }
        else
        {
            if (mouse_check_button_pressed(mb_left) && device_mouse_y_to_gui(0) > 64)
            {
                var _d = stage.ray(device_mouse_x_to_gui(0) / DEMO_W, device_mouse_y_to_gui(0) / DEMO_H), _e = stage.eye;
                add_ball(_e[0] + _d[0] * 2, _e[1] + _d[1] * 2, _e[2] + _d[2] * 2, _e[0] + _d[0] * 24, _e[1] + _d[1] * 24, _e[2] + _d[2] * 24, 44);
            }
            if (keyboard_check_pressed(ord("R"))) again();
            if (keyboard_check(vk_left) || keyboard_check(ord("A"))) yaw -= _dt * 50;
            if (keyboard_check(vk_right) || keyboard_check(ord("D"))) yaw += _dt * 50;
            if (keyboard_check(vk_up) || keyboard_check(ord("W"))) high = min(24, high + _dt * 9);
            if (keyboard_check(vk_down) || keyboard_check(ord("S"))) high = max(1.5, high - _dt * 9);
        }
        _dt *= _speed;
        time += _dt;
        // the ball breaks what it is about to touch, so that it goes through
        for (var _i = 0; _i < TEMPLE_BALLS; _i++)
        {
            if (!jolt_body_get(balls[_i], JoltBodyParam.Enabled)) continue;
            var _v = demo_array(jolt_body_get_velocity(balls[_i])), _l = point_distance_3d(0, 0, 0, _v[0], _v[1], _v[2]);
            if (_l < 7) continue;
            var _t = jolt_body_get_transform(balls[_i]), _steps = ceil(_l * _dt / 0.5);
            for (var _k = 1; _k <= _steps; _k++)
            {
                var _f = _dt * 1.3 * _k / _steps;
                if (damage(_t.x + _v[0] * _f, _t.y + _v[1] * _f, _t.z + _v[2] * _f, 0.75 + _l * 0.016, _v[0], _v[1], _v[2]))
                {
                    if (_l > 25) slow = auto && time < 3.4 ? 0.7 : slow;
                    jolt_body_set_velocity(balls[_i], _v[0] * 0.86, _v[1] * 0.86, _v[2] * 0.86);
                    break;
                }
            }
        }
        var _began = get_timer();
        updates++;
        jolt_world_update(world, _dt);
        jolt_world_write_matrices(world, places, 0, 0, false);
        // pieces of chunks, and chunks that hit something
        for (var _i = 0; _i < TEMPLE_CHUNKS; _i++)
        {
            var _k = chunks[_i];
            if (_k == undefined || _k.made == updates) continue; // made after the matrices were written: it has none yet
            _k.age += _dt;
            var _v = demo_array(jolt_body_get_velocity(_k.body)), _jump = point_distance_3d(_v[0], _v[1], _v[2] + 9.81 * _dt, _k.v[0], _k.v[1], _k.v[2]);
            if (_k.age > 0.15 && _jump > 2.2 || (_k.age > 1 && !jolt_body_get(_k.body, JoltBodyParam.Awake)))
            {
                var _t = jolt_body_get_transform(_k.body), _strong = _jump > 4 && _k.size > 0.8, _o = _k.object;
                split_chunk(_i);
                if (_strong) damage(_t.x, _t.y, _t.z, 1.0, _k.v[0], _k.v[1], _k.v[2], _o);
                continue;
            }
            _k.v = _v;
            var _m = jolt_matrix(places, TEMPLE_PIECES + _i);
            // not with buffer_copy from places: it copies nothing that only an extension has written, and the pieces would be invisible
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
        stage.step_dust(_dt);
        _began = (get_timer() - _began) / 1000;
        ms = lerp(ms, _began, 0.1);
        array_push(this_ms, _began);

        var _far = auto ? 23.5 - 2.5 * dsin(min(90, turn * 9)) : 21, _yaw = auto ? 235 - turn * 2.6 : yaw;
        if (auto) high = 4.2 + turn * 0.35;
        stage.eye = [dcos(_yaw) * _far, dsin(_yaw) * _far, high];
        stage.to = [0, 0, 4.4];
    };
    this_ms = [];

    static draw_all = function()
    {
        for (var _i = 0; _i < array_length(static_parts); _i++) stage.draw_one(static_parts[_i][0], matrix_build_identity(), static_parts[_i][1]);
        for (var _i = 0; _i < array_length(objects); _i++) if (objects[_i].whole != -1) stage.draw_one(objects[_i].whole, matrix_build(0, 0, objects[_i].lift, 0, 0, 0, 1, 1, 1), objects[_i].kind);
        stage.draw_mesh(mesh, places, looks);
        for (var _i = 0; _i < TEMPLE_BALLS; _i++) if (jolt_body_get(balls[_i], JoltBodyParam.Enabled)) stage.draw_one(ball_mesh, jolt_matrix(places, TEMPLE_PIECES + TEMPLE_CHUNKS + _i), Look.Iron);
    };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), 0, 0, 4);
    };
    static draw = function()
    {
        demo_strip();
        demo_text(24, 646, $"{mesh.pieces} pieces, broken in {string_format(break_ms, 0, 0)} ms before the first ball. {jolt_world_get(world, JoltWorldParam.MovingBodies)} moving, physics {string_format(ms, 0, 1)} ms, {fps} fps", c_white, 22);
        demo_text(24, 678, "Click: throw an iron ball    R: again    arrows: around", #ffe9cc, 22);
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
        mesh.destroy();
        for (var _i = 0; _i < array_length(objects); _i++) if (objects[_i].whole != -1) vertex_delete_buffer(objects[_i].whole);
        jolt_destroy_all();
        world = undefined;
        stage.puffs = [];
    };
    static clean = function()
    {
        close();
        vertex_delete_buffer(ball_mesh);
        for (var _i = 0; _i < array_length(static_parts); _i++) vertex_delete_buffer(static_parts[_i][0]);
        stage.destroy();
        buffer_delete(places);
        buffer_delete(looks);
        buffer_delete(spare);
    };
    var _outline = [];
    for (var _i = 0; _i <= 20; _i++) array_push(_outline, _i == 0 || _i == 20 ? 0 : dsin(_i * 9) * 0.55, -dcos(_i * 9) * 0.55);
    _m = fracture_model_create_lathe(_outline, 36);
    ball_mesh = fracture_model_to_vbuff(_m);
    fracture_model_destroy(_m);
    build();
}
