// The self-test: every function, wrong input, damaged files, work in the background, and a picture. A little of it in each frame.

#macro FR_CHECKS 158 // all checks of the self-test

function fr_tests_start()
{
    global.fr_state = {
        lines: [], passed: 0, failed: 0, bad: 0, done: false, part: "", index: -1, at: 0, steps: [], wait: undefined, since: 0, seed: 1, shared: {}, began: current_time,
        parts: [["Basics", fr_basics], ["Making models", fr_making], ["Cutting", fr_cutting], ["Breaking", fr_breaking], ["Physics shapes", fr_shapes], ["What hangs together", fr_hold],
            ["Files", fr_files], ["Wrong input", fr_wrong], ["In the background", fr_background], ["Drawing", fr_drawing], ["Many cuts", fr_many], ["Nothing left over", fr_left]]
    };
}
function fr_tests_step()
{
    var _t = global.fr_state;
    if (_t.done) return;
    if (_t.wait != undefined)
    {
        var _ready = _t.wait();
        if (!_ready && current_time - _t.since < 120000) return;
        fr_ok(_ready, "waited 2 minutes in vain");
        _t.wait = undefined;
    }
    var _began = current_time;
    while (_t.wait == undefined && current_time - _began < 12)
    {
        if (_t.at < array_length(_t.steps))
        {
            var _step = _t.steps[_t.at];
            _t.at++;
            _step();
            continue;
        }
        if (_t.index >= 0) fr_log($"{_t.part}: {_t.failed == _t.bad ? "ok" : "FAILED"}");
        _t.index++;
        if (_t.index >= array_length(_t.parts))
        {
            _t.done = true;
            fr_log($"{_t.passed} passed, {_t.failed} failed, {(current_time - _t.began) div 1000} seconds");
            return;
        }
        _t.part = _t.parts[_t.index][0];
        _t.bad = _t.failed;
        _t.at = 0;
        _t.steps = [_t.parts[_t.index][1]];
    }
}
function fr_log(_line)
{
    array_push(global.fr_state.lines, _line);
    show_debug_message("GFR: " + _line);
}
function fr_ok(_good, _what)
{
    if (_good)
    {
        global.fr_state.passed++;
        return true;
    }
    global.fr_state.failed++;
    if (global.fr_state.failed - global.fr_state.bad <= 20) fr_log($"  FAILED {global.fr_state.part}: {_what}   [{fracture_last_error()}]");
    return false;
}
function fr_same(_value, _expected, _what) { return fr_ok(is_array(_expected) ? is_array(_value) && array_equals(_value, _expected) : _value == _expected, $"{_what}: \"{_value}\", expected \"{_expected}\""); }
function fr_near(_value, _expected, _what, _far = 0.0001) { return fr_ok(abs(_value - _expected) <= _far, $"{_what}: {string_format(_value, 1, 7)}, expected {string_format(_expected, 1, 7)}"); }
/// _value is this FractureError, and the extension says so in words too
function fr_error(_value, _expected, _what)
{
    var _code = fracture_last_error_code();
    return fr_ok(!is_struct(_value) && !is_undefined(_value) && _value == _expected && _code == _expected && fracture_last_error() != "", $"{_what}: {_value}, code {_code}, expected {_expected}");
}
/// undefined, and the same
function fr_nothing(_value, _expected, _what)
{
    var _code = fracture_last_error_code();
    return fr_ok(is_undefined(_value) && _code == _expected && fracture_last_error() != "", $"{_what}: {_value}, code {_code}, expected {_expected}");
}
/// Another step of this part, in a later frame perhaps
function fr_then(_step) { array_push(global.fr_state.steps, _step); }
/// The next step waits until this returns true
function fr_until(_test)
{
    global.fr_state.wait = _test;
    global.fr_state.since = current_time;
}
/// Random whole numbers 0 to _n - 1, the same on every platform
function fr_random(_n)
{
    global.fr_state.seed = (global.fr_state.seed * 16807) mod 2147483647;
    return global.fr_state.seed mod _n;
}
/// All volumes of an array of models
function fr_volume(_models)
{
    var _v = 0;
    for (var _i = 0; _i < array_length(_models); _i++) _v += fracture_model_get_info(_models[_i]).volume;
    return _v;
}
function fr_all_closed(_models)
{
    for (var _i = 0; _i < array_length(_models); _i++) if (!fracture_model_get_info(_models[_i]).closed) return false;
    return true;
}
/// A cup: hollow, open at the top
function fr_cup() { return fracture_model_create_lathe([0, 0, 1, 0, 1.2, 2, 1, 2, 0.8, 0.3, 0, 0.3], 24); }

function fr_basics()
{
    fr_same(fracture_get_version(), "GMFracture 1.0.0", "version");
    fr_ok(fracture_is_ready(), "ready");
    fr_same(fracture_get_model_count(), 0, "no models");
    var _m = fracture_model_create_box(2, 4, 6);
    fr_ok(_m > 0, "a box");
    fr_same(fracture_last_error_code(), FractureError.Ok, "no error");
    fr_same(fracture_last_error(), "", "no message");
    fr_same(fracture_get_model_count(), 1, "one model");
    fr_ok(fracture_model_exists(_m), "it exists");
    var _i = fracture_model_get_info(_m);
    fr_same(_i.triangles, 12, "triangles");
    fr_same(_i.inside, 0, "no cuts");
    fr_near(_i.volume, 48, "volume");
    fr_near(_i.area, 88, "area");
    fr_same(_i.area_inside, 0, "area of cuts");
    fr_same(_i.closed, true, "closed");
    fr_same(_i.bounds, [-1, -2, -3, 1, 2, 3], "bounds");
    fr_near(point_distance_3d(0, 0, 0, _i.center[0], _i.center[1], _i.center[2]), 0, "centre");
    var _c = fracture_model_copy(_m);
    fr_ok(_c > 0 && _c != _m, "a copy");
    fr_same(fracture_model_transform(_c, matrix_build(10, 20, 30, 0, 0, 90, 2, 2, 2)), FractureError.Ok, "transform");
    _i = fracture_model_get_info(_c);
    fr_near(_i.volume, 384, "8 times the volume", 0.01);
    fr_near(_i.bounds[0], 6, "turned and moved", 0.001);
    fr_near(_i.center[2], 30, "its centre", 0.001);
    fr_near(fracture_model_get_info(_m).volume, 48, "the first one is as before");
    fr_same(fracture_model_transform(_c, matrix_build(0, 0, 0, 0, 0, 0, -1, 1, 1)), FractureError.Ok, "a mirror");
    fr_near(fracture_model_get_info(_c).volume, 384, "a mirror keeps the volume", 0.01);
    fr_same(fracture_model_contains(_m, 0.9, 1.9, 2.9), true, "inside");
    fr_same(fracture_model_contains(_m, 1.1, 0, 0), false, "outside");
    fr_same(fracture_model_destroy(_m), FractureError.Ok, "destroy");
    fr_ok(!fracture_model_exists(_m), "it is gone");
    fracture_model_destroy(_c);
}
function fr_making()
{
    var _cup = fr_cup(), _i = fracture_model_get_info(_cup);
    fr_same(_i.closed, true, "a turned cup is closed");
    fr_same(fracture_model_contains(_cup, 0, 0, 1), false, "it is hollow");
    fr_same(fracture_model_contains(_cup, 0, 0, 0.15), true, "it has a bottom");
    fracture_model_destroy(_cup);
    // the inside of a ring that is turned: a closed outline that does not touch the axis
    var _ring = fracture_model_create_lathe([1, 0, 2, 0, 2, 1, 1, 1, 1, 0], 90);
    fr_near(fracture_model_get_info(_ring).volume, 3 * pi, "a ring", 0.02);
    fr_same(fracture_model_get_info(_ring).closed, true, "it is closed");
    fracture_model_destroy(_ring);
    // from a vertex buffer
    var _m = fracture_model_create_box(2, 2, 2, c_red), _size = fracture_model_get_size(_m, FracturePart.All);
    fr_same(_size, 36 * 36, "bytes of a box");
    var _b = buffer_create(_size, buffer_fixed, 1);
    fr_same(fracture_model_write(_m, FracturePart.All, 0, 0, 0, _b, 0), FractureError.Ok, "write");
    buffer_set_used_size(_b, _size);
    var _v = vertex_create_buffer_from_buffer_ext(_b, fracture_vertex_format(), 0, 36), _again = fracture_model_from_vbuff(_v);
    fr_near(fracture_model_get_info(_again).volume, 8, "from a vertex buffer");
    vertex_delete_buffer(_v);
    fracture_model_destroy(_again);
    fr_same(buffer_peek(_b, 24, buffer_u32), $ff0000ff, "its colour");
    fr_near(abs(buffer_peek(_b, 12, buffer_f32)) + abs(buffer_peek(_b, 16, buffer_f32)) + abs(buffer_peek(_b, 20, buffer_f32)), 1, "its normal");
    // only places, 12 bytes for a corner
    var _p = buffer_create(36 * 12, buffer_fixed, 1);
    for (var _k = 0; _k < 36; _k++) for (var _n = 0; _n < 3; _n++) buffer_poke(_p, _k * 12 + _n * 4, buffer_f32, buffer_peek(_b, _k * 36 + _n * 4, buffer_f32));
    _again = fracture_model_from_buffer(_p, -1, 0, { stride: 12 });
    fr_near(fracture_model_get_info(_again).volume, 8, "only places");
    fracture_model_write(_again, FracturePart.All, 0, 0, 0, _b, 0);
    fr_near(abs(buffer_peek(_b, 12, buffer_f32)) + abs(buffer_peek(_b, 16, buffer_f32)) + abs(buffer_peek(_b, 20, buffer_f32)), 1, "normals are made");
    fracture_model_destroy(_again);
    // the other way round
    for (var _k = 0; _k < 12; _k++) for (var _n = 0; _n < 12; _n += 4)
    {
        var _o = buffer_peek(_p, _k * 36 + 12 + _n, buffer_f32);
        buffer_poke(_p, _k * 36 + 12 + _n, buffer_f32, buffer_peek(_p, _k * 36 + 24 + _n, buffer_f32));
        buffer_poke(_p, _k * 36 + 24 + _n, buffer_f32, _o);
    }
    _again = fracture_model_from_buffer(_p, 36, 0, { stride: 12 });
    fr_near(fracture_model_get_info(_again).volume, 8, "triangles that turn the other way");
    fracture_model_write(_again, FracturePart.All, 0, 0, 0, _b, 0);
    fr_near(buffer_peek(_b, 36, buffer_f32), buffer_peek(_p, 12, buffer_f32), "and stay so");
    fracture_model_destroy(_again);
    // an open one: a box without one triangle
    _again = fracture_model_from_buffer(_p, 33, 0, { stride: 12 });
    fr_same(fracture_model_get_info(_again).closed, false, "an open model says so");
    fracture_model_destroy(_again);
    buffer_delete(_p);
    buffer_delete(_b);
    fracture_model_destroy(_m);
}
function fr_cutting()
{
    var _m = fracture_model_create_box(2, 2, 2);
    fracture_model_set_inside(_m, c_lime, 0.5);
    var _h = fracture_model_slice(_m, 0.5, 0, 0, 3, 0, 0);
    fr_same(array_length(_h), 2, "two halves");
    var _f = fracture_model_get_info(_h[0]), _b = fracture_model_get_info(_h[1]);
    fr_near(_f.volume, 2, "the front");
    fr_near(_b.volume, 6, "the back");
    fr_ok(_f.closed && _b.closed, "both are closed");
    fr_near(_f.area_inside, 4, "the face of the cut");
    fr_near(_f.center[0], 0.75, "the front's centre");
    fr_same(fracture_model_get_size(_h[0], FracturePart.Inside), _f.inside * 108, "only the cut");
    fr_same(fracture_model_get_size(_h[0], FracturePart.Outside) + fracture_model_get_size(_h[0], FracturePart.Inside), fracture_model_get_size(_h[0], FracturePart.All), "both parts");
    var _w = buffer_create(fracture_model_get_size(_h[0], FracturePart.Inside), buffer_fixed, 1);
    fracture_model_write(_h[0], FracturePart.Inside, 0.5, 0, 0, _w, 0);
    fr_near(buffer_peek(_w, 0, buffer_f32), 0, "the cut is at the new origin");
    fr_near(buffer_peek(_w, 12, buffer_f32), -1, "and looks back");
    fr_same(buffer_peek(_w, 24, buffer_u32), $ff00ff00, "with its own colour");
    buffer_delete(_w);
    fracture_models_destroy(_h);
    _h = fracture_model_slice(_m, 5, 0, 0, 1, 0, 0);
    fr_ok(_h[0] == 0 && fracture_model_get_info(_h[1]).volume == 8, "beside it: everything is behind");
    fracture_model_destroy(_h[1]);
    fr_near(fracture_model_get_info(_m).volume, 8, "the model itself stays");
    fracture_model_destroy(_m);
    // a cut through a cup leaves a face with a hole, or two faces
    _m = fr_cup();
    var _all = fracture_model_get_info(_m).volume;
    _h = fracture_model_slice(_m, 0, 0, 1, 0, 0, 1);
    fr_near(fr_volume(_h), _all, "a cut with a hole", 0.0001);
    fr_ok(fr_all_closed(_h), "closed");
    fr_same(array_length(fracture_model_get_neighbours(_h[0])), 0, "no neighbours after a slice");
    fracture_models_destroy(_h);
    // down through the middle, and across: the walls are two parts
    _h = fracture_model_slice(_m, 0.95, 0, 0, 1, 0, 0);
    var _p = fracture_model_separate(_h[0]);
    fr_near(fr_volume(_p), fracture_model_get_info(_h[0]).volume, "separate keeps the volume", 0.0001);
    fracture_models_destroy(_p);
    fracture_models_destroy(_h);
    _h = fracture_model_slice(_m, 0, 0, 0.5, 0, 0.02, 1);
    var _q = fracture_model_slice(_h[0], 0, 0.3, 0, 0, 1, 0), _r = fracture_model_slice(_q[1], 0, -0.3, 0, 0, 1, 0);
    _p = fracture_model_separate(_r[0]);
    fr_same(array_length(_p), 2, "a band through a cup: two walls");
    fr_ok(fr_all_closed(_p), "both closed");
    fracture_models_destroy(_p);
    fracture_models_destroy(_r);
    fracture_models_destroy(_q);
    fracture_models_destroy(_h);
    fracture_model_destroy(_m);
}
function fr_breaking()
{
    var _m = fr_cup(), _all = fracture_model_get_info(_m).volume, _names = ["even", "impact", "glass", "bricks"];
    for (var _i = 0; _i < 4; _i++)
    {
        var _p = fracture_model_break(_m, { pattern: _i, count: 30, seed: 4, x: 1.1, z: 1, nx: 1, nz: 0, radius: 0.6 });
        fr_ok(array_length(_p) > 5, $"{_names[_i]}: {array_length(_p)} pieces");
        fr_near(fr_volume(_p), _all, $"{_names[_i]}: the volume", _all * 0.00002);
        fr_ok(fr_all_closed(_p), $"{_names[_i]}: all are closed");
        var _good = true;
        for (var _k = 0; _k < array_length(_p); _k++)
        {
            var _n = fracture_model_get_neighbours(_p[_k]), _sum = 0;
            for (var _j = 0; _j < array_length(_n); _j += 2)
            {
                _sum += _n[_j + 1];
                var _o = fracture_model_get_neighbours(_p[_n[_j]]), _back = false;
                for (var _l = 0; _l < array_length(_o); _l += 2) _back = _back || _o[_l] == _k;
                _good = _good && _back;
            }
            _good = _good && abs(_sum - fracture_model_get_info(_p[_k]).area_inside) < 0.01;
        }
        fr_ok(_good, $"{_names[_i]}: neighbours know each other, and their faces");
        fracture_models_destroy(_p);
    }
    var _a = fracture_model_break(_m, { count: 12, seed: 9 }), _b = fracture_model_break(_m, { count: 12, seed: 9 }), _c = fracture_model_break(_m, { count: 12, seed: 10 });
    fr_same(fracture_model_get_info(_a[3]).volume, fracture_model_get_info(_b[3]).volume, "the same seed: the same pieces");
    fr_ok(fracture_model_get_info(_a[3]).volume != fracture_model_get_info(_c[3]).volume, "another seed: others");
    fracture_models_destroy(_b);
    fracture_models_destroy(_c);
    var _again = fracture_model_break(_a[0], { count: 4 });
    fr_near(fr_volume(_again), fracture_model_get_info(_a[0]).volume, "a piece breaks again", 0.0001);
    fracture_models_destroy(_again);
    fracture_models_destroy(_a);
    fracture_model_destroy(_m);
    _m = fracture_model_create_box(4, 2, 2);
    _a = fracture_model_break(_m, { points: [-1, 0, 0, 1, 0, 0] });
    fr_same(array_length(_a), 2, "own points");
    fr_near(fracture_model_get_info(_a[0]).volume, 8, "half each");
    fr_same(fracture_model_get_neighbours(_a[0]), [1, 4], "one neighbour with 4 square units");
    fracture_models_destroy(_a);
    _a = fracture_model_break(_m);
    fr_ok(array_length(_a) >= 15, "without options");
    fracture_models_destroy(_a);
    fracture_model_destroy(_m);
}
function fr_shapes()
{
    var _m = fracture_model_create_box(2, 4, 6), _b = buffer_create(256 * 12, buffer_fixed, 1), _n = fracture_model_write_hull(_m, 32, 10, 0, 0, _b, 0), _good = true;
    fr_same(_n, 8, "a box has 8 corners");
    for (var _i = 0; _i < _n; _i++) _good = _good && abs(abs(buffer_peek(_b, _i * 12, buffer_f32) + 10) - 1) < 0.001 && abs(abs(buffer_peek(_b, _i * 12 + 4, buffer_f32)) - 2) < 0.001;
    fr_ok(_good, "they are where they should be");
    fracture_model_destroy(_m);
    _m = fr_cup();
    _n = fracture_model_write_hull(_m, 20, 0, 0, 0, _b, 0);
    fr_ok(_n >= 12 && _n <= 20, $"a cup: {_n} corners");
    fracture_model_destroy(_m);
    buffer_delete(_b);
}
function fr_hold()
{
    // a row of 10 boxes, held at both ends
    var _m = fracture_model_create_box(10, 1, 1), _points = [];
    for (var _i = 0; _i < 10; _i++) array_push(_points, _i - 4.5, 0, 0);
    var _p = fracture_model_break(_m, { points: _points }), _l = new FractureLinks(_p);
    fr_same(array_length(_p), 10, "ten pieces");
    fr_same(array_length(_l.links[4]), 4, "one in the middle has two neighbours");
    fr_same(_l.anchor(-5, -1, -1, -4, 1, 1), 1, "the left end stands");
    fr_same(_l.anchor(4, -1, -1, 5, 1, 1), 1, "the right end too");
    var _r = _l.hit(-1.5, 0, 0, 0.4);
    fr_same(_r.loose, [3], "one is hit");
    fr_same(array_length(_r.groups), 0, "nothing falls: both sides are held");
    _r = _l.hit(2.5, 0, 0, 0.4);
    fr_same(_r.loose, [7], "another one is hit");
    fr_same(array_length(_r.groups), 1, "what is between them falls");
    array_sort(_r.groups[0], true);
    fr_same(_r.groups[0], [4, 5, 6], "together");
    fr_same(array_length(_l.hit(0, 0, 0, 1).loose), 0, "what fell can't be hit again");
    _r = _l.release(0);
    fr_same(_r.groups, [[1, 2]], "the end lets go");
    fracture_models_destroy(_p);
    fracture_model_destroy(_m);
}
function fr_files()
{
    var _m = fr_cup(), _p = fracture_model_break(_m, { count: 12 }), _b = fracture_save_buffer(_p);
    fr_ok(_b >= 0, "save into a buffer");
    var _q = fracture_load_buffer(_b);
    fr_same(array_length(_q), array_length(_p), "all pieces are back");
    fr_same(fracture_model_get_info(_q[5]).volume, fracture_model_get_info(_p[5]).volume, "the same volume");
    fr_same(fracture_model_get_info(_q[5]).inside, fracture_model_get_info(_p[5]).inside, "the same faces");
    fr_same(fracture_model_get_neighbours(_q[5]), fracture_model_get_neighbours(_p[5]), "the same neighbours");
    fracture_models_destroy(_q);
    buffer_delete(_b);
    fr_same(fracture_save(_p, "gmfracture_test.bin"), FractureError.Ok, "save a file");
    _q = fracture_load("gmfracture_test.bin");
    fr_same(array_length(_q), array_length(_p), "load it");
    fracture_models_destroy(_q);
    file_delete("gmfracture_test.bin");
    fr_same(array_length(fracture_load("no such file.bin")), 0, "a file that is not there");
    _b = buffer_create(100, buffer_fixed, 1);
    buffer_fill(_b, 0, buffer_u8, 7, 100);
    fr_same(array_length(fracture_load_buffer(_b)), 0, "100 bytes of nothing");
    fr_same(fracture_last_error_code(), FractureError.InvalidData, "and why");
    buffer_poke(_b, 0, buffer_u32, 0x31524647);
    fr_same(array_length(fracture_load_buffer(_b)), 0, "a broken file");
    buffer_delete(_b);
    fr_same(fracture_save_buffer([_p[0]]), -1, "one piece of a break alone");
    fr_same(fracture_last_error_code(), FractureError.InvalidArgument, "is not possible: its neighbours are missing");
    fracture_models_destroy(_p);
    fracture_model_destroy(_m);
}
function fr_wrong()
{
    var _none = 987654, _m = fracture_model_create_box(2, 2, 2), _b = buffer_create(400, buffer_fixed, 1);
    fr_same(fracture_model_exists(_none), false, "no such model");
    fr_error(fracture_model_destroy(_none), FractureError.InvalidHandle, "destroy nothing");
    fr_error(fracture_model_copy(_none), FractureError.InvalidHandle, "copy nothing");
    fr_nothing(fracture_model_get_info(_none), FractureError.InvalidHandle, "info of nothing");
    fr_error(fracture_model_transform(_none, matrix_build_identity()), FractureError.InvalidHandle, "transform nothing");
    fr_error(fracture_model_set_inside(_none, 0, 1), FractureError.InvalidHandle, "colour nothing");
    fr_error(fracture_model_get_size(_none, 0), FractureError.InvalidHandle, "size of nothing");
    fr_error(fracture_model_write(_none, 0, 0, 0, 0, _b, 0), FractureError.InvalidHandle, "write nothing");
    fr_error(fracture_model_write_hull(_none, 8, 0, 0, 0, _b, 0), FractureError.InvalidHandle, "shape of nothing");
    fr_same(array_length(fracture_model_slice(_none, 0, 0, 0, 1, 0, 0)), 0, "slice nothing");
    fr_same(array_length(fracture_model_break(_none)), 0, "break nothing");
    fr_same(array_length(fracture_model_separate(_none)), 0, "separate nothing");
    fr_error(fracture_model_transform(_m, [1, 2, 3]), FractureError.InvalidArgument, "half a matrix");
    fr_error(fracture_model_transform(_m, matrix_build(0, 0, 0, 0, 0, 0, 1, 1, 0)), FractureError.InvalidArgument, "a flat matrix");
    fr_error(fracture_model_get_size(_m, 5), FractureError.InvalidArgument, "no such part");
    fr_error(fracture_model_write(_m, 0, 0, 0, 0, _b, 0), FractureError.BufferTooSmall, "a small buffer");
    fr_error(fracture_model_write(_m, 0, 0, 0, 0, _b, -4), FractureError.InvalidArgument, "a negative offset");
    fr_error(fracture_model_write_hull(_m, 2, 0, 0, 0, _b, 0), FractureError.InvalidArgument, "2 corners");
    fr_same(array_length(fracture_model_slice(_m, 0, 0, 0, 0, 0, 0)), 0, "no direction");
    fr_same(fracture_last_error_code(), FractureError.InvalidArgument, "that is an error");
    fr_same(array_length(fracture_model_break(_m, { count: 0 })), 0, "0 pieces");
    fr_same(array_length(fracture_model_break(_m, { pattern: 9 })), 0, "no such pattern");
    fr_same(array_length(fracture_model_break(_m, { radius: 0 })), 0, "no radius");
    fr_same(array_length(fracture_model_break(_m, { x: NaN })), 0, "no number");
    fr_same(fracture_last_error_code(), FractureError.InvalidArgument, "that is an error too");
    fr_error(fracture_model_from_buffer(_b, 4), FractureError.InvalidArgument, "4 corners");
    fr_error(fracture_model_from_buffer(_b, 36), FractureError.BufferTooSmall, "more corners than bytes");
    fr_error(fracture_model_from_buffer(_b, 9), FractureError.InvalidData, "triangles without a size");
    fr_error(fracture_model_from_buffer(_b, 9, 0, { stride: 20, normal: 12 }), FractureError.InvalidArgument, "a layout that does not fit");
    fr_near(fracture_model_get_info(_m).volume, 8, "nothing of that changed the model");
    buffer_delete(_b);
    fracture_model_destroy(_m);
}
function fr_background()
{
    var _s = global.fr_state.shared, _m = fr_cup();
    _s.pieces = undefined;
    _s.volume = fracture_model_get_info(_m).volume;
    fr_ok(fracture_model_break_async(_m, { count: 40 }, function(_pieces) { global.fr_state.shared.pieces = _pieces; }), "break in the background");
    fracture_model_destroy(_m); // it does not need it any more
    fr_until(function() { return global.fr_state.shared.pieces != undefined; });
    fr_then(function()
    {
        var _s = global.fr_state.shared;
        fr_near(fr_volume(_s.pieces), _s.volume, "all pieces came", 0.0002);
        fracture_models_destroy(_s.pieces);
        fr_same(fracture_model_break_async(987654, {}, function() {}), false, "nothing to break");
    });
}
function fr_drawing()
{
    // red outside, green inside: the picture of a half from the side of the cut
    var _m = fracture_model_create_box(4, 4, 4, c_red);
    fracture_model_set_inside(_m, c_lime, 1);
    var _h = fracture_model_slice(_m, 0, 0, 0, 0, 1, 0), _v = fracture_model_to_vbuff(_h[0]), _w = fracture_model_to_vbuff(_h[1]);
    var _s = surface_create(64, 64), _old = [matrix_get(matrix_view), matrix_get(matrix_projection)], _colors = [];
    for (var _i = 0; _i < 3; _i++)
    {
        surface_set_target(_s);
        draw_clear(c_black);
        matrix_set(matrix_view, matrix_build_lookat(0, -10, 0, 0, 0, 0, 0, 0, 1));
        matrix_set(matrix_projection, matrix_build_projection_ortho(8, 8, 0.1, 100));
        gpu_set_cullmode(cull_noculling);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        if (_i < 2) vertex_submit(_i == 0 ? _v : _w, pr_trianglelist, -1);
        else
        {
            var _mesh = new FractureMesh(_h);
            matrix_set(matrix_world, matrix_build(_mesh.centers[0][0], _mesh.centers[0][1], _mesh.centers[0][2], 0, 0, 0, 1, 1, 1));
            _mesh.draw_piece(0);
            matrix_set(matrix_world, matrix_build_identity());
            fr_same(_mesh.pieces, 2, "a mesh of two pieces");
            fr_near(_mesh.volumes[0], 32, "its volume");
            _mesh.destroy();
        }
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        surface_reset_target();
        array_push(_colors, surface_getpixel(_s, 32, 32), surface_getpixel(_s, 4, 4));
    }
    matrix_set(matrix_view, _old[0]);
    matrix_set(matrix_projection, _old[1]);
    surface_free(_s);
    vertex_delete_buffer(_v);
    vertex_delete_buffer(_w);
    fracture_models_destroy(_h);
    fracture_model_destroy(_m);
    fr_same(_colors[0], c_lime, "the face of the cut is green");
    fr_same(_colors[1], c_black, "nothing beside it");
    fr_same(_colors[2], c_red, "the outside is red");
    fr_same(_colors[4], c_lime, "the same from the mesh");
}
/// 200 cuts one after the other, at random: the volume stays, all pieces stay closed
function fr_many()
{
    var _s = global.fr_state.shared;
    _s.many = [fr_cup()];
    _s.volume = fracture_model_get_info(_s.many[0]).volume;
    for (var _i = 0; _i < 8; _i++) fr_then(function()
    {
        var _s = global.fr_state.shared;
        repeat (25)
        {
            var _k = fr_random(array_length(_s.many)), _c = fracture_model_get_info(_s.many[_k]).center;
            var _h = fracture_model_slice(_s.many[_k], _c[0], _c[1], _c[2], fr_random(201) - 100, fr_random(201) - 100, fr_random(200) + 1);
            if (_h[0] == 0 || _h[1] == 0)
            {
                fracture_models_destroy(_h);
                continue;
            }
            fracture_model_destroy(_s.many[_k]);
            _s.many[_k] = _h[0];
            array_push(_s.many, _h[1]);
        }
    });
    fr_then(function()
    {
        var _s = global.fr_state.shared;
        fr_ok(array_length(_s.many) > 150, $"{array_length(_s.many)} pieces after 200 cuts");
        fr_near(fr_volume(_s.many), _s.volume, "the volume after 200 cuts", _s.volume * 0.0001);
        fr_ok(fr_all_closed(_s.many), "all are closed");
        fracture_models_destroy(_s.many);
    });
    fr_then(function()
    {
        // how fast: a vase of 9,216 triangles
        var _outline = [];
        for (var _i = 0; _i <= 48; _i++) array_push(_outline, _i == 0 || _i == 48 ? 0 : dsin(_i * 3.75), -dcos(_i * 3.75));
        var _m = fracture_model_create_lathe(_outline, 96), _t = get_timer(), _n = fracture_model_get_info(_m).triangles;
        var _p = fracture_model_break(_m, { count: 100 }), _a = (get_timer() - _t) / 1000;
        fracture_models_destroy(_p);
        _t = get_timer();
        repeat (20) fracture_models_destroy(fracture_model_slice(_m, 0.1, 0, 0, 1, 0.2, 0.1));
        fr_log($"  speed: a ball of {_n} triangles: into 100 pieces {string_format(_a, 0, 1)} ms, one cut {string_format((get_timer() - _t) / 20000, 0, 2)} ms");
        fracture_model_destroy(_m);
    });
}
function fr_left()
{
    fr_same(fracture_get_model_count(), 0, "no model is left");
    fracture_model_create_box(1, 1, 1);
    fracture_shutdown();
    fr_same(fracture_get_model_count(), 0, "shutdown takes the rest");
    fr_ok(fracture_model_create_box(1, 1, 1) > 0, "and it still works afterwards");
    fracture_shutdown();
}
