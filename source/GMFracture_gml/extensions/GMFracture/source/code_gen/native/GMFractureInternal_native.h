// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class FractureError : std::int32_t
    {
        Ok = 0,
        InvalidHandle = -1,
        InvalidArgument = -2,
        OutOfMemory = -3,
        BufferTooSmall = -4,
        InvalidData = -5
    };

    enum class FracturePattern : std::int32_t
    {
        Even = 0,
        Impact = 1,
        Glass = 2,
        Bricks = 3
    };

    enum class FracturePart : std::int32_t
    {
        All = 0,
        Outside = 1,
        Inside = 2
    };

}


namespace gm_structs
{
    struct FractureInfo;

    struct FractureInfo
    {
        double triangles;
        double inside;
        double volume;
        double area;
        double area_inside;
        bool closed;
        std::vector<double> center;
        std::vector<double> bounds;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::FractureInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::FractureInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.triangles);
        gm::wire::codec::writeValue(_buf, obj.inside);
        gm::wire::codec::writeValue(_buf, obj.volume);
        gm::wire::codec::writeValue(_buf, obj.area);
        gm::wire::codec::writeValue(_buf, obj.area_inside);
        gm::wire::codec::writeValue(_buf, obj.closed);
        gm::wire::codec::writeValue(_buf, obj.center);
        gm::wire::codec::writeValue(_buf, obj.bounds);
    }

    template<>
    inline gm_structs::FractureInfo readValue<gm_structs::FractureInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::FractureInfo obj;
        obj.triangles = gm::wire::codec::readValue<double>(_buf);
        obj.inside = gm::wire::codec::readValue<double>(_buf);
        obj.volume = gm::wire::codec::readValue<double>(_buf);
        obj.area = gm::wire::codec::readValue<double>(_buf);
        obj.area_inside = gm::wire::codec::readValue<double>(_buf);
        obj.closed = gm::wire::codec::readValue<bool>(_buf);
        obj.center = gm::wire::codec::readVector<double>(_buf);
        obj.bounds = gm::wire::codec::readVector<double>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::FractureInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

}

std::string fracture_get_version();
bool fracture_is_ready();
std::int32_t fracture_last_error_code();
std::string fracture_last_error();
std::int32_t fracture_get_model_count();
void fracture_shutdown();
bool fracture_model_exists(double model);
std::int32_t fracture_model_destroy(double model);
double fracture_model_copy(double model);
std::optional<gm_structs::FractureInfo> fracture_model_get_info(double model);
std::int32_t fracture_model_transform(double model, const std::vector<double>& matrix);
std::int32_t fracture_model_set_inside(double model, double colour, double texture);
bool fracture_model_contains(double model, double x, double y, double z);
std::vector<double> fracture_model_slice(double model, double x, double y, double z, double nx, double ny, double nz);
std::vector<double> fracture_model_separate(double model);
std::vector<double> fracture_model_get_neighbours(double model);
double fracture_model_get_size(double model, double part);
std::int32_t fracture_model_write(double model, double part, double x, double y, double z, gm::wire::GMBuffer destination, double offset);
double fracture_model_write_hull(double model, double most, double x, double y, double z, gm::wire::GMBuffer destination, double offset);
double __fracture_model_create(gm::wire::GMBuffer buffer, double offset, double count, const std::vector<double>& layout);
std::vector<double> __fracture_model_break(double model, const std::vector<double>& options);
double __fracture_model_break_async(double model, const std::vector<double>& options, const gm::wire::GMFunction& callback);
std::vector<double> __fracture_job_take(double job);
double __fracture_hold_file(const std::vector<double>& models);
std::int32_t __fracture_held_read(gm::wire::GMBuffer destination, double offset);
std::vector<double> __fracture_read_file(gm::wire::GMBuffer buffer, double offset, double size);
