// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum FractureError
{
    Ok = 0,
    InvalidHandle = -1,
    InvalidArgument = -2,
    OutOfMemory = -3,
    BufferTooSmall = -4,
    InvalidData = -5
}

enum FracturePattern
{
    Even = 0,
    Impact = 1,
    Glass = 2,
    Bricks = 3
}

enum FracturePart
{
    All = 0,
    Outside = 1,
    Inside = 2
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.FractureInfo}
 */
function FractureInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1046002415;

    self.triangles = undefined;
    self.inside = undefined;
    self.volume = undefined;
    self.area = undefined;
    self.area_inside = undefined;
    self.closed = undefined;
    self.center = undefined;
    self.bounds = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __FractureInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.FractureInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __FractureInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: triangles, type: Float64
        if (!is_numeric(self.triangles)) show_error($"{_where} :: self.triangles expected number", true);
        buffer_write(_buffer, buffer_f64, self.triangles);

        // field: inside, type: Float64
        if (!is_numeric(self.inside)) show_error($"{_where} :: self.inside expected number", true);
        buffer_write(_buffer, buffer_f64, self.inside);

        // field: volume, type: Float64
        if (!is_numeric(self.volume)) show_error($"{_where} :: self.volume expected number", true);
        buffer_write(_buffer, buffer_f64, self.volume);

        // field: area, type: Float64
        if (!is_numeric(self.area)) show_error($"{_where} :: self.area expected number", true);
        buffer_write(_buffer, buffer_f64, self.area);

        // field: area_inside, type: Float64
        if (!is_numeric(self.area_inside)) show_error($"{_where} :: self.area_inside expected number", true);
        buffer_write(_buffer, buffer_f64, self.area_inside);

        // field: closed, type: Bool
        if (!is_bool(self.closed)) show_error($"{_where} :: self.closed expected bool", true);
        buffer_write(_buffer, buffer_bool, self.closed);

        // field: center, type: Float64[]
        if (!is_array(self.center)) show_error($"{_where} :: self.center expected array", true);
        var __length__ = array_length(self.center);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.center[_i])) show_error($"{_where} :: self.center[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.center[_i]);
        }

        // field: bounds, type: Float64[]
        if (!is_array(self.bounds)) show_error($"{_where} :: self.bounds expected array", true);
        var __length__ = array_length(self.bounds);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.bounds[_i])) show_error($"{_where} :: self.bounds[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.bounds[_i]);
        }

    }
}

/**
 * @func __FractureInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.FractureInfo}
 * @ignore
 */
function __FractureInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new FractureInfo();
    with (_inst)
    {
        // field: triangles, type: Float64
        self.triangles = buffer_read(_buffer, buffer_f64);

        // field: inside, type: Float64
        self.inside = buffer_read(_buffer, buffer_f64);

        // field: volume, type: Float64
        self.volume = buffer_read(_buffer, buffer_f64);

        // field: area, type: Float64
        self.area = buffer_read(_buffer, buffer_f64);

        // field: area_inside, type: Float64
        self.area_inside = buffer_read(_buffer, buffer_f64);

        // field: closed, type: Bool
        self.closed = bool(buffer_read(_buffer, buffer_bool));

        // field: center, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.center = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.center[_i] = buffer_read(_buffer, buffer_f64);
        }

        // field: bounds, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.bounds = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.bounds[_i] = buffer_read(_buffer, buffer_f64);
        }

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function fracture_get_version (no wrapper is required)


// Skipping function fracture_is_ready (no wrapper is required)


// Skipping function fracture_last_error_code (no wrapper is required)


// Skipping function fracture_last_error (no wrapper is required)


// Skipping function fracture_get_model_count (no wrapper is required)


// Skipping function fracture_shutdown (no wrapper is required)


// Skipping function fracture_model_exists (no wrapper is required)


// Skipping function fracture_model_destroy (no wrapper is required)


// Skipping function fracture_model_copy (no wrapper is required)


/**
 * @param {Real} _model
 * @returns {Struct.FractureInfo}
 */
function fracture_model_get_info(_model)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __fracture_model_get_info(_model, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    if (buffer_read(__ret_buffer__, buffer_bool))
    {
        __result__ = __FractureInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    else
    {
        __result__ = undefined;
    }
    return __result__;
}

/**
 * @param {Real} _model
 * @param {Array[Real]} _matrix
 * @returns {Real}
 */
function fracture_model_transform(_model, _matrix)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _matrix, type: Float64[]
    if (!is_array(_matrix)) show_error($"{_GMFUNCTION_} :: _matrix expected array", true);
    var __length__ = array_length(_matrix);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_matrix[_i])) show_error($"{_GMFUNCTION_} :: _matrix[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _matrix[_i]);
    }

    var __return_value__ = __fracture_model_transform(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function fracture_model_set_inside (no wrapper is required)


// Skipping function fracture_model_contains (no wrapper is required)


/**
 * @param {Real} _model
 * @param {Real} _x
 * @param {Real} _y
 * @param {Real} _z
 * @param {Real} _nx
 * @param {Real} _ny
 * @param {Real} _nz
 * @returns {Array[Real]}
 */
function fracture_model_slice(_model, _x, _y, _z, _nx, _ny, _nz)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _x, type: Float64
    if (!is_numeric(_x)) show_error($"{_GMFUNCTION_} :: _x expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _x);

    // param: _y, type: Float64
    if (!is_numeric(_y)) show_error($"{_GMFUNCTION_} :: _y expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _y);

    // param: _z, type: Float64
    if (!is_numeric(_z)) show_error($"{_GMFUNCTION_} :: _z expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _z);

    // param: _nx, type: Float64
    if (!is_numeric(_nx)) show_error($"{_GMFUNCTION_} :: _nx expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _nx);

    // param: _ny, type: Float64
    if (!is_numeric(_ny)) show_error($"{_GMFUNCTION_} :: _ny expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _ny);

    // param: _nz, type: Float64
    if (!is_numeric(_nz)) show_error($"{_GMFUNCTION_} :: _nz expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _nz);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __fracture_model_slice(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/**
 * @param {Real} _model
 * @returns {Array[Real]}
 */
function fracture_model_separate(_model)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __fracture_model_separate(_model, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/**
 * @param {Real} _model
 * @returns {Array[Real]}
 */
function fracture_model_get_neighbours(_model)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __fracture_model_get_neighbours(_model, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

// Skipping function fracture_model_get_size (no wrapper is required)


/**
 * @param {Real} _model
 * @param {Real} _part
 * @param {Real} _x
 * @param {Real} _y
 * @param {Real} _z
 * @param {Id.Buffer} _destination
 * @param {Real} _offset
 * @returns {Real}
 */
function fracture_model_write(_model, _part, _x, _y, _z, _destination, _offset)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _part, type: Float64
    if (!is_numeric(_part)) show_error($"{_GMFUNCTION_} :: _part expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _part);

    // param: _x, type: Float64
    if (!is_numeric(_x)) show_error($"{_GMFUNCTION_} :: _x expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _x);

    // param: _y, type: Float64
    if (!is_numeric(_y)) show_error($"{_GMFUNCTION_} :: _y expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _y);

    // param: _z, type: Float64
    if (!is_numeric(_z)) show_error($"{_GMFUNCTION_} :: _z expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _z);

    // param: _destination, type: Buffer
    if (!buffer_exists(_destination)) show_error($"{_GMFUNCTION_} :: _destination expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    __GMFracture_queue_buffer(buffer_get_address(_destination), buffer_get_size(_destination));
    var __return_value__ = __fracture_model_write(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _model
 * @param {Real} _most
 * @param {Real} _x
 * @param {Real} _y
 * @param {Real} _z
 * @param {Id.Buffer} _destination
 * @param {Real} _offset
 * @returns {Real}
 */
function fracture_model_write_hull(_model, _most, _x, _y, _z, _destination, _offset)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _most, type: Float64
    if (!is_numeric(_most)) show_error($"{_GMFUNCTION_} :: _most expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _most);

    // param: _x, type: Float64
    if (!is_numeric(_x)) show_error($"{_GMFUNCTION_} :: _x expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _x);

    // param: _y, type: Float64
    if (!is_numeric(_y)) show_error($"{_GMFUNCTION_} :: _y expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _y);

    // param: _z, type: Float64
    if (!is_numeric(_z)) show_error($"{_GMFUNCTION_} :: _z expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _z);

    // param: _destination, type: Buffer
    if (!buffer_exists(_destination)) show_error($"{_GMFUNCTION_} :: _destination expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    __GMFracture_queue_buffer(buffer_get_address(_destination), buffer_get_size(_destination));
    var __return_value__ = __fracture_model_write_hull(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _count
 * @param {Array[Real]} _layout
 * @returns {Real}
 */
function __fracture_model_create(_buffer, _offset, _count, _layout)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    // param: _count, type: Float64
    if (!is_numeric(_count)) show_error($"{_GMFUNCTION_} :: _count expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _count);

    // param: _layout, type: Float64[]
    if (!is_array(_layout)) show_error($"{_GMFUNCTION_} :: _layout expected array", true);
    var __length__ = array_length(_layout);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_layout[_i])) show_error($"{_GMFUNCTION_} :: _layout[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _layout[_i]);
    }

    __GMFracture_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = ____fracture_model_create(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _model
 * @param {Array[Real]} _options
 * @returns {Array[Real]}
 */
function __fracture_model_break(_model, _options)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _options, type: Float64[]
    if (!is_array(_options)) show_error($"{_GMFUNCTION_} :: _options expected array", true);
    var __length__ = array_length(_options);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_options[_i])) show_error($"{_GMFUNCTION_} :: _options[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _options[_i]);
    }

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____fracture_model_break(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/**
 * @param {Real} _model
 * @param {Array[Real]} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function __fracture_model_break_async(_model, _options, _callback)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMFracture_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _model, type: Float64
    if (!is_numeric(_model)) show_error($"{_GMFUNCTION_} :: _model expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _model);

    // param: _options, type: Float64[]
    if (!is_array(_options)) show_error($"{_GMFUNCTION_} :: _options expected array", true);
    var __length__ = array_length(_options);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_options[_i])) show_error($"{_GMFUNCTION_} :: _options[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _options[_i]);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____fracture_model_break_async(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _job
 * @returns {Array[Real]}
 */
function __fracture_job_take(_job)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____fracture_job_take(_job, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/**
 * @param {Array[Real]} _models
 * @returns {Real}
 */
function __fracture_hold_file(_models)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _models, type: Float64[]
    if (!is_array(_models)) show_error($"{_GMFUNCTION_} :: _models expected array", true);
    var __length__ = array_length(_models);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_models[_i])) show_error($"{_GMFUNCTION_} :: _models[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _models[_i]);
    }

    var __return_value__ = ____fracture_hold_file(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _destination
 * @param {Real} _offset
 * @returns {Real}
 */
function __fracture_held_read(_destination, _offset)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _destination, type: Buffer
    if (!buffer_exists(_destination)) show_error($"{_GMFUNCTION_} :: _destination expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    __GMFracture_queue_buffer(buffer_get_address(_destination), buffer_get_size(_destination));
    var __return_value__ = ____fracture_held_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Array[Real]}
 */
function __fracture_read_file(_buffer, _offset, _size)
{
    var __available__ = __GMFracture_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    __GMFracture_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = ____fracture_read_file(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/// @ignore
function __GMFracture_get_decoders()
{
    static __decoders__ = [
        __FractureInfo_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMFracture_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(function(_buffer, _size) {
        // tools/patch_callbacks_web.py
        var _n = __GMFracture_invocation_handler(_buffer, _size);
        if (_n > 0 && os_browser != browser_not_a_browser)
        {
            var _b = __ext_core_get_async_buffer(); // writes "undefined" over the first byte
            buffer_set_used_size(_b, _n);
            buffer_poke(_b, 0, buffer_u8, EXT_CORE_GM_TYPE_ARRAY);
        }
        return _n;
    }, __GMFracture_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMFracture_is_available()
{
    static __available__ = extension_exists("GMFracture");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export FractureError, FracturePattern, FracturePart, FractureInfo, fracture_model_get_info, fracture_model_transform, fracture_model_slice, fracture_model_separate, fracture_model_get_neighbours, fracture_model_write, fracture_model_write_hull, __fracture_model_create, __fracture_model_break, __fracture_model_break_async, __fracture_job_take, __fracture_hold_file, __fracture_held_read, __fracture_read_file
