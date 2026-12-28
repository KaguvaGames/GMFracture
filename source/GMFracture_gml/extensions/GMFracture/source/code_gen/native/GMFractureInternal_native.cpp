// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMFractureInternal_native.h"
#include "GMFractureInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMFracture_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMFracture_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__fracture_get_version()
{
    static std::string __result;
    __result = fracture_get_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__fracture_is_ready()
{
    auto&& __result = fracture_is_ready();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_last_error_code()
{
    auto&& __result = fracture_last_error_code();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__fracture_last_error()
{
    static std::string __result;
    __result = fracture_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__fracture_get_model_count()
{
    auto&& __result = fracture_get_model_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_shutdown()
{
    fracture_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__fracture_model_exists(double model)
{
    auto&& __result = fracture_model_exists(static_cast<double>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_destroy(double model)
{
    auto&& __result = fracture_model_destroy(static_cast<double>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_copy(double model)
{
    auto&& __result = fracture_model_copy(static_cast<double>(model));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_get_info(double model, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = fracture_model_get_info(static_cast<double>(model));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: optional<struct FractureInfo>
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__fracture_model_transform(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: matrix, type: Float64[]
    std::vector<double> matrix = gm::wire::codec::readVector<double>(__br);

    auto&& __result = fracture_model_transform(model, matrix);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_set_inside(double model, double colour, double texture)
{
    auto&& __result = fracture_model_set_inside(static_cast<double>(model), static_cast<double>(colour), static_cast<double>(texture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_contains(double model, double x, double y, double z)
{
    auto&& __result = fracture_model_contains(static_cast<double>(model), static_cast<double>(x), static_cast<double>(y), static_cast<double>(z));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_slice(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: x, type: Float64
    double x = gm::wire::codec::readValue<double>(__br);

    // field: y, type: Float64
    double y = gm::wire::codec::readValue<double>(__br);

    // field: z, type: Float64
    double z = gm::wire::codec::readValue<double>(__br);

    // field: nx, type: Float64
    double nx = gm::wire::codec::readValue<double>(__br);

    // field: ny, type: Float64
    double ny = gm::wire::codec::readValue<double>(__br);

    // field: nz, type: Float64
    double nz = gm::wire::codec::readValue<double>(__br);

    auto&& __result = fracture_model_slice(model, x, y, z, nx, ny, nz);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__fracture_model_separate(double model, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = fracture_model_separate(static_cast<double>(model));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__fracture_model_get_neighbours(double model, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = fracture_model_get_neighbours(static_cast<double>(model));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__fracture_model_get_size(double model, double part)
{
    auto&& __result = fracture_model_get_size(static_cast<double>(model), static_cast<double>(part));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_write(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: part, type: Float64
    double part = gm::wire::codec::readValue<double>(__br);

    // field: x, type: Float64
    double x = gm::wire::codec::readValue<double>(__br);

    // field: y, type: Float64
    double y = gm::wire::codec::readValue<double>(__br);

    // field: z, type: Float64
    double z = gm::wire::codec::readValue<double>(__br);

    // field: destination, type: Buffer
    gm::wire::GMBuffer destination = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    auto&& __result = fracture_model_write(model, part, x, y, z, destination, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__fracture_model_write_hull(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: most, type: Float64
    double most = gm::wire::codec::readValue<double>(__br);

    // field: x, type: Float64
    double x = gm::wire::codec::readValue<double>(__br);

    // field: y, type: Float64
    double y = gm::wire::codec::readValue<double>(__br);

    // field: z, type: Float64
    double z = gm::wire::codec::readValue<double>(__br);

    // field: destination, type: Buffer
    gm::wire::GMBuffer destination = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    auto&& __result = fracture_model_write_hull(model, most, x, y, z, destination, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____fracture_model_create(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    // field: count, type: Float64
    double count = gm::wire::codec::readValue<double>(__br);

    // field: layout, type: Float64[]
    std::vector<double> layout = gm::wire::codec::readVector<double>(__br);

    auto&& __result = __fracture_model_create(buffer, offset, count, layout);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____fracture_model_break(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: options, type: Float64[]
    std::vector<double> options = gm::wire::codec::readVector<double>(__br);

    auto&& __result = __fracture_model_break(model, options);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____fracture_model_break_async(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: model, type: Float64
    double model = gm::wire::codec::readValue<double>(__br);

    // field: options, type: Float64[]
    std::vector<double> options = gm::wire::codec::readVector<double>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __fracture_model_break_async(model, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____fracture_job_take(double job, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __fracture_job_take(static_cast<double>(job));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____fracture_hold_file(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: models, type: Float64[]
    std::vector<double> models = gm::wire::codec::readVector<double>(__br);

    auto&& __result = __fracture_hold_file(models);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____fracture_held_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: destination, type: Buffer
    gm::wire::GMBuffer destination = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    auto&& __result = __fracture_held_read(destination, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____fracture_read_file(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    auto&& __result = __fracture_read_file(buffer, offset, size);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

