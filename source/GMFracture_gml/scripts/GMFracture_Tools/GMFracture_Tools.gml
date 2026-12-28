// GMFracture: making models, breaking them, drawing the pieces, and what still hangs together. Every function: docs/GUIDE.md

/// @desc The format of the corners that fracture_model_write writes: place, normal, colour, texture. 36 bytes
function fracture_vertex_format()
{
    static _format = undefined;
    if (_format == undefined)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_colour();
        vertex_format_add_texcoord();
        _format = vertex_format_end();
    }
    return _format;
}

// ------------------------------------------------------------------------------------------------------------------- making models

/// @desc A model from triangles in a buffer. It must be closed: every edge with two triangles
/// @param {Id.Buffer} _buffer
/// @param {Real} [_count] corners, 3 for each triangle. -1: up to the end of the buffer
/// @param {Real} [_offset] where the first corner is
/// @param {Struct} [_layout] where the parts of a corner are, in bytes: { stride, position, normal, color, texture }. A part that is missing: -1. Default: fracture_vertex_format
/// @returns {Real} the model, or a negative FractureError
function fracture_model_from_buffer(_buffer, _count = -1, _offset = 0, _layout = undefined)
{
    var _l = _layout == undefined ? [36, 0, 12, 24, 28] : [_layout[$ "stride"] ?? 36, _layout[$ "position"] ?? 0, _layout[$ "normal"] ?? -1, _layout[$ "color"] ?? -1, _layout[$ "texture"] ?? -1];
    if (_count < 0) _count = max(0, (buffer_get_size(_buffer) - _offset) div max(1, _l[0]));
    return __fracture_model_create(_buffer, _offset, _count, _l);
}

/// @desc The same from a vertex buffer that is not frozen.
function fracture_model_from_vbuff(_vbuff, _layout = undefined)
{
    var _count = vertex_get_number(_vbuff), _b = buffer_create_from_vertex_buffer(_vbuff, buffer_fixed, 1);
    if (_b < 0) return FractureError.InvalidArgument;
    var _model = fracture_model_from_buffer(_b, _count, 0, _layout);
    buffer_delete(_b);
    return _model;
}

/// @desc A box around 0, 0, 0
function fracture_model_create_box(_width, _depth, _height, _color = c_white)
{
    static _sides = [[1, 0, 0, 0, 1, 0, 0, 0, 1], [-1, 0, 0, 0, -1, 0, 0, 0, 1], [0, 1, 0, -1, 0, 0, 0, 0, 1], [0, -1, 0, 1, 0, 0, 0, 0, 1], [0, 0, 1, 1, 0, 0, 0, 1, 0], [0, 0, -1, -1, 0, 0, 0, 1, 0]];
    static _corners = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
    var _b = buffer_create(36 * 36, buffer_fixed, 1);
    for (var _i = 0; _i < 6; _i++) for (var _k = 0; _k < 12; _k += 2)
    {
        var _s = _sides[_i], _u = _corners[_k] * 2 - 1, _v = _corners[_k + 1] * 2 - 1;
        __fracture_corner(_b, (_s[0] + _s[3] * _u + _s[6] * _v) * _width / 2, (_s[1] + _s[4] * _u + _s[7] * _v) * _depth / 2, (_s[2] + _s[5] * _u + _s[8] * _v) * _height / 2,
            _s[0], _s[1], _s[2], _color, _corners[_k], 1 - _corners[_k + 1]);
    }
    var _model = fracture_model_from_buffer(_b);
    buffer_delete(_b);
    return _model;
}

/// @desc A turned model: a vase, a column, a plate, a ball. The outline goes up on the outside, starts and ends at the axis (radius 0)
/// @param {Array<Real>} _outline [radius, z, radius, z...]
/// @param {Real} [_sides]
/// @param {Real} [_smooth] corners of the outline flatter than this many degrees are round
/// @param {Function} [_shape] function(angle, z) that returns a factor for the radius, for example for the grooves of a column
function fracture_model_create_lathe(_outline, _sides = 32, _color = c_white, _smooth = 40, _shape = undefined)
{
    var _n = array_length(_outline) div 2;
    if (_n < 3) return FractureError.InvalidArgument;
    // the normals of each part of the outline at its two ends
    var _nr = [], _nz = [];
    for (var _i = 0; _i < _n - 1; _i++)
    {
        var _dr = _outline[_i * 2 + 2] - _outline[_i * 2], _dz = _outline[_i * 2 + 3] - _outline[_i * 2 + 1], _l = max(0.0000001, point_distance(0, 0, _dr, _dz));
        _nr[_i] = _dz / _l;
        _nz[_i] = -_dr / _l;
    }
    var _limit = dcos(_smooth), _b = buffer_create((_n - 1) * _sides * 216, buffer_fixed, 1);
    static _corners = [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1];
    var _place = function(_outline, _sides, _shape, _k, _i) // the corner _k of the outline at the side _i
    {
        var _a = (_i mod _sides) * 360 / _sides, _r = _outline[_k * 2], _z = _outline[_k * 2 + 1];
        if (_shape != undefined) _r *= _shape(_a, _z);
        return [dcos(_a) * _r, dsin(_a) * _r, _z];
    };
    for (var _i = 0; _i < _n - 1; _i++)
    {
        var _ends = [_nr[_i], _nz[_i], _nr[_i], _nz[_i]];
        if (_i > 0 && _nr[_i] * _nr[_i - 1] + _nz[_i] * _nz[_i - 1] > _limit)
        {
            _ends[0] += _nr[_i - 1];
            _ends[1] += _nz[_i - 1];
        }
        if (_i < _n - 2 && _nr[_i] * _nr[_i + 1] + _nz[_i] * _nz[_i + 1] > _limit)
        {
            _ends[2] += _nr[_i + 1];
            _ends[3] += _nz[_i + 1];
        }
        for (var _s = 0; _s < _sides; _s++) for (var _k = 0; _k < 12; _k += 2)
        {
            var _side = _s + _corners[_k], _up = _corners[_k + 1], _p = _place(_outline, _sides, _shape, _i + _up, _side), _a = _side * 360 / _sides;
            var _tx = -dsin(_a), _ty = dcos(_a);
            if (_shape != undefined) // the direction along the grooves
            {
                var _q = _place(_outline, 3600, _shape, _i + _up, round(_a * 10) + 3601), _w = _place(_outline, 3600, _shape, _i + _up, round(_a * 10) + 3599);
                var _tl = point_distance(_q[0], _q[1], _w[0], _w[1]);
                if (_tl > 0.0000001)
                {
                    _tx = (_q[0] - _w[0]) / _tl;
                    _ty = (_q[1] - _w[1]) / _tl;
                }
            }
            var _r = _ends[_up * 2], _z = _ends[_up * 2 + 1], _l = max(0.0000001, point_distance(0, 0, _r, _z));
            __fracture_corner(_b, _p[0], _p[1], _p[2], _ty * _r / _l, -_tx * _r / _l, _z / _l, _color, _side / _sides, 1 - (_i + _up) / (_n - 1));
        }
    }
    var _model = fracture_model_from_buffer(_b);
    buffer_delete(_b);
    return _model;
}
/// @ignore
function __fracture_corner(_b, _x, _y, _z, _nx, _ny, _nz, _color, _u, _v)
{
    buffer_write(_b, buffer_f32, _x);
    buffer_write(_b, buffer_f32, _y);
    buffer_write(_b, buffer_f32, _z);
    buffer_write(_b, buffer_f32, _nx);
    buffer_write(_b, buffer_f32, _ny);
    buffer_write(_b, buffer_f32, _nz);
    buffer_write(_b, buffer_u32, (_color & $ffffff) | $ff000000);
    buffer_write(_b, buffer_f32, _u);
    buffer_write(_b, buffer_f32, _v);
}

// ------------------------------------------------------------------------------------------------------------------- breaking

/// @desc Breaks a model. Returns the pieces, new models, in an array ([] after an error). The model itself stays
/// @param {Real} _model
/// @param {Struct} [_options] all are optional. count: how many pieces, about (20). pattern: FracturePattern. seed: another number, other pieces (1).
/// x, y, z: the point of Impact and Glass. nx, ny, nz: the side Glass looks to. radius: how large the damage is, for Impact and Glass (1).
/// split: parts that don't touch become pieces of their own (true). points: [x, y, z, x, y, z...] one piece around each, in place of a pattern
function fracture_model_break(_model, _options = {})
{
    return __fracture_model_break(_model, __fracture_options(_options));
}
/// @desc The same in the background: the game goes on (browsers stop for a moment)
/// @param {Function} _callback function(pieces): [] when it was not possible
/// @returns {Bool} true: the callback will come
function fracture_model_break_async(_model, _options, _callback)
{
    var _go = method({ callback: _callback }, function(_job, _code) { callback(__fracture_job_take(_job)); });
    return __fracture_model_break_async(_model, __fracture_options(_options), _go) > 0;
}
/// @ignore
function __fracture_options(_o)
{
    var _split = (_o[$ "split"] ?? true) ? 1 : 0, _points = _o[$ "points"];
    if (_points != undefined) return array_concat([-1, _split], _points);
    return [_o[$ "pattern"] ?? FracturePattern.Even, _o[$ "count"] ?? 20, _o[$ "seed"] ?? 1, _o[$ "x"] ?? 0, _o[$ "y"] ?? 0, _o[$ "z"] ?? 0, _o[$ "nx"] ?? 0, _o[$ "ny"] ?? 0, _o[$ "nz"] ?? 1, _o[$ "radius"] ?? 1, _split];
}

/// @desc Destroys all models of an array
function fracture_models_destroy(_models)
{
    for (var _i = 0; _i < array_length(_models); _i++) if (_models[_i] != 0) fracture_model_destroy(_models[_i]);
}

// ------------------------------------------------------------------------------------------------------------------- files

/// @desc Saves the pieces of a break, to load them in the game instead of breaking there
/// @returns {Real} FractureError
function fracture_save(_models, _path)
{
    var _b = fracture_save_buffer(_models);
    if (_b < 0) return fracture_last_error_code();
    buffer_save(_b, _path);
    buffer_delete(_b);
    return FractureError.Ok;
}
/// @desc The same into a new buffer. -1 after an error
function fracture_save_buffer(_models)
{
    var _size = __fracture_hold_file(_models);
    if (_size < 0) return -1;
    var _b = buffer_create(_size, buffer_fixed, 1);
    __fracture_held_read(_b, 0);
    if (os_browser == browser_not_a_browser) buffer_set_used_size(_b, _size);
    var _small = buffer_compress(_b, 0, _size);
    buffer_delete(_b);
    return _small;
}
/// @desc Returns the pieces, [] after an error. In a browser use buffer_load_async and fracture_load_buffer
function fracture_load(_path)
{
    if (!file_exists(_path)) return [];
    var _b = buffer_load(_path);
    if (_b < 0) return [];
    var _models = fracture_load_buffer(_b);
    buffer_delete(_b);
    return _models;
}
function fracture_load_buffer(_buffer)
{
    // "GFR1" directly, or compressed
    var _open = buffer_get_size(_buffer) >= 4 && buffer_peek(_buffer, 0, buffer_u32) == 0x31524647;
    if (_open) return __fracture_read_file(_buffer, 0, -1);
    if (buffer_get_size(_buffer) < 8 || buffer_peek(_buffer, 0, buffer_u8) != 0x78) return __fracture_read_file(_buffer, 0, -1); // gives the error
    var _b = buffer_decompress(_buffer);
    if (_b < 0) return [];
    var _models = __fracture_read_file(_b, 0, -1);
    buffer_delete(_b);
    return _models;
}

// ------------------------------------------------------------------------------------------------------------------- drawing

/// @desc A frozen vertex buffer of a model, in fracture_vertex_format. x, y, z: the point that becomes 0, 0, 0
/// @returns {Id.VertexBuffer} or -1 when that part has no triangles
function fracture_model_to_vbuff(_model, _part = FracturePart.All, _x = 0, _y = 0, _z = 0)
{
    var _size = fracture_model_get_size(_model, _part);
    if (_size <= 0) return -1;
    var _b = buffer_create(_size, buffer_fixed, 1);
    fracture_model_write(_model, _part, _x, _y, _z, _b, 0);
    buffer_set_used_size(_b, _size); // the extension's writes don't move it, and browsers look at it
    var _v = vertex_create_buffer_from_buffer_ext(_b, fracture_vertex_format(), 0, _size div 36);
    buffer_delete(_b);
    vertex_freeze(_v);
    return _v;
}

/// @desc All pieces in one vertex buffer, each around its own centre of gravity (rounded a little), so that a matrix can move it.
/// centers[i]: [x, y, z], volumes[i], first[i] and count[i]: its corners in vbuff
/// @param {Array<Real>} _models
/// @param {Real} [_batch] more than 1: the alpha of the colour is the piece's number in its group of that many, for shaders that draw a group with one call
function FractureMesh(_models, _batch = 1) constructor
{
    pieces = array_length(_models);
    batch = _batch;
    centers = array_create(pieces);
    volumes = array_create(pieces, 0);
    bounds = array_create(pieces);
    first = array_create(pieces, 0);
    count = array_create(pieces, 0);
    vertices = 0;
    vbuff = -1;
    for (var _i = 0; _i < pieces; _i++)
    {
        first[_i] = vertices;
        count[_i] = max(0, fracture_model_get_size(_models[_i], FracturePart.All)) div 36;
        vertices += count[_i];
    }
    if (vertices > 0)
    {
        var _b = buffer_create(vertices * 36, buffer_fixed, 1);
        for (var _i = 0; _i < pieces; _i++)
        {
            var _info = fracture_model_get_info(_models[_i]);
            if (_info == undefined) continue;
            // round centres: then the place of a corner around the centre, plus the centre, is exactly the corner, and pieces show no gaps
            var _far = 1;
            for (var _k = 0; _k < 6; _k++) _far = max(_far, abs(_info.bounds[_k]));
            var _unit = power(2, ceil(log2(_far)) - 14);
            for (var _k = 0; _k < 3; _k++) _info.center[_k] = round(_info.center[_k] / _unit) * _unit;
            centers[_i] = _info.center;
            volumes[_i] = _info.volume;
            bounds[_i] = _info.bounds;
            fracture_model_write(_models[_i], FracturePart.All, _info.center[0], _info.center[1], _info.center[2], _b, first[_i] * 36);
            if (batch > 1) for (var _k = 0; _k < count[_i]; _k++) buffer_poke(_b, (first[_i] + _k) * 36 + 27, buffer_u8, _i mod batch);
        }
        buffer_set_used_size(_b, vertices * 36);
        vbuff = vertex_create_buffer_from_buffer_ext(_b, fracture_vertex_format(), 0, vertices);
        vertex_freeze(vbuff);
        buffer_delete(_b);
    }

    /// @desc Draws one piece with the world matrix that is set now
    static draw_piece = function(_i, _texture = -1)
    {
        if (count[_i] > 0) vertex_submit_ext(vbuff, pr_trianglelist, _texture, first[_i], count[_i]);
    };
    /// @desc Draws `_count` pieces from `_from` on with one call: for shaders with batch matrices
    static draw_group = function(_from, _count, _texture = -1)
    {
        var _last = min(pieces, _from + _count) - 1;
        if (_last < _from) return;
        var _n = first[_last] + count[_last] - first[_from];
        if (_n > 0) vertex_submit_ext(vbuff, pr_trianglelist, _texture, first[_from], _n);
    };
    static destroy = function()
    {
        if (vbuff != -1) vertex_delete_buffer(vbuff);
        vbuff = -1;
    };
}

// ------------------------------------------------------------------------------------------------------------------- what hangs together

/// @desc Knows which pieces hold which, so that a building falls only where nothing carries it any more. Give it the pieces of one break, say
/// which ones stand firmly (anchor), and tell it about damage (hit)
/// @param {Array<Real>} _models all pieces of one fracture_model_break or fracture_load
/// @param {Real} [_least] faces smaller than this area hold nothing
function FractureLinks(_models, _least = 0) constructor
{
    pieces = array_length(_models);
    links = array_create(pieces);       // for each piece: [other, strength, other, strength...]. The strength starts as the area between them
    centers = array_create(pieces);
    anchored = array_create(pieces, false);
    held = array_create(pieces, true);  // false: it fell
    for (var _i = 0; _i < pieces; _i++)
    {
        var _near = fracture_model_get_neighbours(_models[_i]), _keep = [], _info = fracture_model_get_info(_models[_i]);
        for (var _k = 0; _k < array_length(_near); _k += 2) if (_near[_k + 1] > _least) array_push(_keep, _near[_k], _near[_k + 1]);
        links[_i] = _keep;
        centers[_i] = _info == undefined ? [0, 0, 0] : _info.center;
    }

    /// @desc These pieces stand by themselves: all with their centre in the box
    static anchor = function(_x1, _y1, _z1, _x2, _y2, _z2)
    {
        var _n = 0;
        for (var _i = 0; _i < pieces; _i++)
        {
            var _c = centers[_i];
            if (_c[0] < min(_x1, _x2) || _c[0] > max(_x1, _x2) || _c[1] < min(_y1, _y2) || _c[1] > max(_y1, _y2) || _c[2] < min(_z1, _z2) || _c[2] > max(_z1, _z2)) continue;
            anchored[_i] = true;
            _n++;
        }
        return _n;
    };
    /// @desc Damage: pieces with their centre in the ball come loose. Returns { loose: [pieces that were hit], groups: [[pieces that lost their hold
    /// and fall together]...] }
    static hit = function(_x, _y, _z, _radius)
    {
        var _loose = [];
        for (var _i = 0; _i < pieces; _i++)
        {
            if (!held[_i] || point_distance_3d(_x, _y, _z, centers[_i][0], centers[_i][1], centers[_i][2]) > _radius) continue;
            held[_i] = false;
            array_push(_loose, _i);
        }
        return { loose: _loose, groups: array_length(_loose) > 0 ? fall() : [] };
    };
    /// @desc One piece comes loose. Returns the same as hit
    static release = function(_piece)
    {
        if (_piece < 0 || _piece >= pieces || !held[_piece]) return { loose: [], groups: [] };
        held[_piece] = false;
        return { loose: [_piece], groups: fall() };
    };
    /// @desc Which held pieces have no way to an anchored one any more: groups that still hang together. They are not held after this
    static fall = function()
    {
        var _seen = array_create(pieces, false), _groups = [];
        for (var _i = 0; _i < pieces; _i++) if (held[_i] && anchored[_i] && !_seen[_i]) __walk(_i, _seen);
        for (var _i = 0; _i < pieces; _i++)
        {
            if (!held[_i] || _seen[_i]) continue;
            var _group = __walk(_i, _seen);
            array_push(_groups, _group);
        }
        for (var _i = 0; _i < array_length(_groups); _i++) for (var _k = 0; _k < array_length(_groups[_i]); _k++) held[_groups[_i][_k]] = false;
        return _groups;
    };
    /// @ignore
    static __walk = function(_from, _seen)
    {
        var _list = [_from];
        _seen[@ _from] = true;
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _l = links[_list[_i]];
            for (var _k = 0; _k < array_length(_l); _k += 2)
            {
                var _o = _l[_k];
                if (_seen[_o] || !held[_o]) continue;
                _seen[@ _o] = true;
                array_push(_list, _o);
            }
        }
        return _list;
    };
}
