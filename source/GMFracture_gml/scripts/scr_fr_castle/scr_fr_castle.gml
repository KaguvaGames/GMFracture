// The castle: walls and a tower, each stone is one piece. Take enough stones away at the foot, and the tower comes down

function DemoCastlePage(_film = "") constructor
{
    title = "The castle";
    auto = _film != "";
    time = 0;
    clock = 0;
    opened = current_time;
    speed = [];
    look = { yaw: 262, high: 4, far: 30 };
    stage = new DemoRichStage(25, Mood.Day);
    stage.fov = 46;
    stage.glow = [1, 0.25];
    world = undefined;
    slow_left = 0;
    shake = 0;
    fixed = [];
    #macro CASTLE_ROW 0.6
    #macro CASTLE_AROUND 14
    var _m = fracture_model_create_lathe([0, -1, 280, -1, 280, 0, 0, 0], 48);
    array_push(fixed, [demo_vbuff(_m), Rich.Grass]);
    // two towers that never break, with their battlements
    towers = [[-14.5, 1.0], [14.5, 1.0]];
    var _list = [fracture_model_create_lathe([0, 0, 3.3, 0, 3.0, 1.2, 2.9, 8.4, 3.35, 9.2, 3.35, 9.6, 2.7, 9.6, 2.7, 9.0, 0, 9.0], 56)];
    for (var _i = 0; _i < 9; _i++)
    {
        _m = demo_box_at(3.03, 0, 9.9, 0.65, 1.15, 1.0);
        fracture_model_transform(_m, matrix_build(0, 0, 0, 0, 0, _i * 40, 1, 1, 1));
        array_push(_list, _m);
    }
    side_tower = demo_merge(_list);
    _list = [];
    random_set_seed(12);
    for (var _i = 0; _i < 46; _i++) // trees
    {
        var _a = random_range(8, 172), _far = random_range(15, 60), _s = random_range(0.8, 1.5);
        if (_i > 37)
        {
            _a = _i mod 2 == 0 ? random_range(196, 216) : random_range(324, 344);
            _far = random_range(17, 24);
        }
        _m = fracture_model_create_lathe([0, 0, 0.18, 0, 0.16, 0.9, 1.5, 0.75, 0.75, 2.3, 1.15, 2.2, 0.5, 3.7, 0.8, 3.6, 0, 5.6], 11, c_white, 80);
        fracture_model_transform(_m, matrix_build(dcos(_a) * _far, dsin(_a) * _far, 0, 0, 0, random(360), _s, _s, _s * random_range(1, 1.4)));
        array_push(_list, _m);
    }
    array_push(fixed, [demo_merge(_list), Rich.Tree]);

    static build = function()
    {
        random_set_seed(2);
        ruins = new DemoRuins(stage, 1024, 48, 12, 0.5);
        world = ruins.world;
        ruins.dust_color = #d8c8a8;
        ruins.dust_size = 2.1;
        ruins.strength = 1.5;
        for (var _i = 0; _i < 2; _i++) jolt_body_create(world, jolt_shape_create_cylinder(3, 10, 2), JoltBody.Static, towers[_i][0], towers[_i][1], 5, 0, 0, 0);
        var _began = get_timer();
        // the tower: a ring of stones in each row
        var _m = fracture_model_create_lathe([0, 0, 3.35, 0, 3.05, 1.2, 2.95, 11.4, 3.5, 12.3, 3.5, 13.8, 2.7, 13.8, 2.7, 12.6, 2.1, 12.3, 2.1, 0.6, 0, 0.6], 56), _at = [0, 0, 0.3];
        fracture_model_set_inside(_m, c_black, 1);
        for (var _row = 0; _row < 23; _row++) for (var _k = 0; _k < CASTLE_AROUND; _k++)
        {
            var _a = (_k * 2 + 1 - 0.5 * (_row & 1)) / (CASTLE_AROUND * 2) * 360;
            array_push(_at, dcos(_a) * 2.7, dsin(_a) * 2.7, (_row + 0.5) * CASTLE_ROW);
        }
        tower = ruins.add(fracture_model_break(_m, { points: _at }), { kind: Rich.Tower, back: 0.75, loose: 0.88, whole: fracture_model_to_vbuff(_m) });
        ruins.objects[tower].links.anchor(-9, -9, -9, 9, 9, 0.62);
        fracture_model_destroy(_m);
        // its roof
        _m = fracture_model_create_lathe([0, 0, 4.0, 0, 3.95, 0.14, 2.35, 2.5, 1.2, 4.9, 0.16, 7.6, 0, 7.9], 40, c_white, 30);
        fracture_model_set_inside(_m, c_black, 1);
        roof = ruins.add(fracture_model_break(_m, { count: 40, seed: 3 }), { kind: Rich.Roof, z: 13.8, density: 900, whole: fracture_model_to_vbuff(_m) });
        ruins.objects[roof].links.anchor(-9, -9, -9, 9, 9, 99);
        fracture_model_destroy(_m);
        // the walls
        for (var _s = 0; _s < 2; _s++)
        {
            _m = demo_box_at(0, 0, 3.9, 9.3, 1.5, 7.8);
            fracture_model_set_inside(_m, c_black, 1);
            _at = [];
            for (var _row = 0; _row < 13; _row++) for (var _k = -4; _k <= 4; _k++) array_push(_at, (_k + 0.5) * 1.24 - 0.31 * (_row & 1), 0, (_row + 0.5) * CASTLE_ROW);
            var _models = fracture_model_break(_m, { points: _at });
            fracture_model_destroy(_m);
            var _n = ruins.add(_models, { kind: Rich.Wall, back: 0.5, loose: 0.88, x: _s == 0 ? -7.5 : 7.5, y: 0.8 });
            var _o = ruins.objects[_n];
            _o.links.anchor(-99, -99, -9, 99, 99, 0.62);
            for (var _i = 0; _i < _o.count; _i++)
            {
                var _c = _o.links.centers[_i];
                if (_c[2] > 7.3 && (floor((_c[0] - _o.x) / 1.24 + 20) & 1)) ruins.leave_out(_o, _i);
            }
        }
        break_ms = (get_timer() - _began) / 1000;
        ruins.on_hit = method(self, hit);
        ruins.ready();
        time = 0;
        stands = true;
        slow_left = 0;
        // clock, where to
        events = [[0.05, -7.6, 0.2, 4.6], [0.85, -6.2, 0.2, 2.8], [1.5, -8.6, 0.2, 2.2], [2.3, -2.3, -1.4, 2.0], [2.8, -0.7, -2.5, 1.7], [3.3, -2.6, 0.1, 1.5], [3.75, 0.9, -2.5, 2.6], [4.15, -1.6, -2.2, 3.4], [4.6, 1.9, -2.0, 3.0]];
    };
    /// Does what is left of each row still carry the tower?
    static hit = function(_object, _x, _y, _z)
    {
        shake = max(shake, 0.5);
        if (!stands || _object != tower) return;
        var _o = ruins.objects[tower], _all = array_create(24, 0), _held = array_create(24, 0), _dx = 0, _dy = 0;
        for (var _k = 0; _k < _o.count; _k++)
        {
            var _c = _o.links.centers[_k], _row = clamp(floor(_c[2] / CASTLE_ROW), 0, 23);
            if (point_distance(0, 0, _c[0], _c[1]) < 1) continue;
            _all[_row]++;
            if (_o.links.held[_k]) _held[_row]++;
            else if (_c[2] < 6)
            {
                _dx += _c[0];
                _dy += _c[1];
            }
        }
        _dx *= 0.6; // the walls beside it are in the way
        for (var _row = 12; _row > 2; _row--)
        {
            if (_held[_row] > _all[_row] * 0.68) continue;
            stands = false;
            slow_left = 2.4;
            var _l = max(0.1, point_distance(0, 0, _dx, _dy)), _list = [], _r = ruins.objects[roof];
            ruins.show_pieces(_r);
            for (var _k = 0; _k < _r.count; _k++) if (_r.links.held[_k])
            {
                _r.links.held[_k] = false;
                array_push(_list, _r.first + _k);
            }
            for (var _k = 0; _k < _o.count; _k++)
            {
                var _c = _o.links.centers[_k], _side = (_c[0] * _dx + _c[1] * _dy) / _l;
                if (!_o.links.held[_k]) continue;
                if (_c[2] > (_row + 1) * CASTLE_ROW) array_push(_list, _o.first + _k);
                else if (_c[2] > 0.9 && _side > -1.1) ruins.let_go(_o.first + _k, _dx / _l * random_range(2, 6), _dy / _l * random_range(2, 6), 0.5); // the stones under it on that side give way
                else continue;
                _o.links.held[_k] = false;
            }
            var _c = ruins.make_chunk(_o, _list, [_dx / _l * 3.2, _dy / _l * 3.2, 0], [-_dy / _l * 18, _dx / _l * 18, 0]);
            repeat (demo_small() ? 20 : 70)
            {
                var _a = random(360);
                stage.puff(dcos(_a) * 3.4, dsin(_a) * 3.4, random_range(0.5, 9), random_range(1.8, 3.2), dcos(_a) * random_range(1, 4), dsin(_a) * random_range(1, 4), random_range(0, 1.6), #f2e8d4);
            }
            if (_c != undefined)
            {
                _c.wait = 0.2; // then each stone falls for itself
                _c.jump = 0;
            }
            return;
        }
    };
    static step = function(_seconds)
    {
        if (world == undefined) return;
        var _dt = auto ? 1 / 60 : min(0.05, _seconds);
        clock += _dt;
        stage.time = clock;
        shake = max(0, shake - _dt * 1.6);
        if (auto || obj_fr_app.autotest)
        {
            while (array_length(events) > 0 && clock >= events[0][0])
            {
                var _e = events[0];
                array_delete(events, 0, 1);
                ruins.throw_ball(_e[1] - 9, -30, 3.5, _e[1], _e[2], _e[3], 52);
            }
        }
        else
        {
            demo_around(look, _dt, 1, 22);
            if (demo_clicked())
            {
                var _d = stage.ray(device_mouse_x_to_gui(0) / DEMO_W, device_mouse_y_to_gui(0) / DEMO_H), _e = stage.eye;
                ruins.throw_ball(_e[0] + _d[0] * 2, _e[1] + _d[1] * 2, _e[2] + _d[2] * 2, _e[0] + _d[0] * 28, _e[1] + _d[1] * 28, _e[2] + _d[2] * 28, 52);
            }
            if (keyboard_check_pressed(ord("R"))) return again();
        }
        slow_left = max(0, slow_left - _dt);
        _dt *= slow_left > 0 ? 0.55 : 1;
        time += _dt;
        ruins.step(_dt);
        stage.step_dust(_dt);
        var _s = shake * shake * 0.12;
        if (auto)
        {
            stage.eye = [-10.5 + clock * 0.55, -31 - clock * 0.3, 2.2 + clock * 0.22];
            stage.to = [-4.2 + clock * 0.10, 0, 8.6 + random_range(-_s, _s)];
        }
        else
        {
            stage.eye = [dcos(look.yaw) * look.far, dsin(look.yaw) * look.far, look.high];
            stage.to = [random_range(-_s, _s), 0, 7.5];
        }
    };
    static draw_all = function()
    {
        for (var _i = 0; _i < array_length(fixed); _i++) stage.draw_one(fixed[_i][0], matrix_build_identity(), fixed[_i][1]);
        for (var _i = 0; _i < 2; _i++) stage.draw_one(side_tower, matrix_build(towers[_i][0], towers[_i][1], 0, 0, 0, 0, 1, 1, 1), Rich.Tower);
        ruins.draw();
        ruins.draw_balls();
    };
    static scene = function()
    {
        if (world == undefined) return;
        stage.draw(method(self, draw_all), -2, 0, 7);
    };
    static draw = function()
    {
        demo_strip();
        demo_text(24, 646, $"{ruins.mesh.pieces} stones, cut in {string_format(break_ms, 0, 0)} ms. {jolt_world_get(world, JoltWorldParam.MovingBodies)} moving, {fps} fps", c_white, 22);
        demo_text(24, 678, "Click: an iron ball. Hit the tower's foot, and it comes down    R: again    arrows: around", #ffe9cc, 22);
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
    };
    static clean = function()
    {
        close();
        for (var _i = 0; _i < array_length(fixed); _i++) vertex_delete_buffer(fixed[_i][0]);
        vertex_delete_buffer(side_tower);
        stage.destroy();
    };
    build();
}
