// GMFracture extension: the GML functions (declarations generated from spec.gmidl in code_gen/native). The work is in src/core.
#include "GMFracture_native.h"

#include "solid.h"
#include "web.h"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstring>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <new>
#include <optional>
#include <stdexcept>

#if !defined(__EMSCRIPTEN__)
#include <condition_variable>
#include <mutex>
#include <thread>
#endif

using namespace gmfracture;
using gm::wire::GMBuffer;
using gm::wire::GMFunction;

#define GMFRACTURE_VERSION "1.0.0"

namespace
{

struct Model
{
    Solid solid;
    Inside look;
};
using ModelPtr = std::shared_ptr<const Model>; // work in the background keeps the one it began with

// Only the game's thread touches these
int gErrorCode = Ok;
std::string gError;
std::map<double, ModelPtr> gModels;
double gNext = 1;
List<unsigned char> gHeld;

int bad(int code, std::string message)
{
    gErrorCode = code;
    gError = std::move(message);
    return code;
}
int good(int value = Ok)
{
    gErrorCode = Ok;
    gError.clear();
    return value;
}
double good(double value)
{
    good();
    return value;
}

// Runs f; memory that runs out becomes an error
template <typename F> double careful(F&& f)
{
#if defined(__cpp_exceptions) || defined(_CPPUNWIND)
    try
    {
        return static_cast<double>(f());
    }
    catch (const std::bad_alloc&)
    {
        return bad(OutOfMemory, "not enough memory");
    }
    catch (const std::length_error&)
    {
        return bad(OutOfMemory, "not enough memory");
    }
#else
    return static_cast<double>(f());
#endif
}

// ---------------------------------------------------------------------------------------------------------------------
// Work in the background: one thread that breaks models while the game goes on
// ---------------------------------------------------------------------------------------------------------------------

class Worker
{
public:
    ~Worker() { stop(); }
#if defined(__EMSCRIPTEN__) // no threads: now
    void add(std::function<void()> job) { job(); }
    void stop() {}
#else
    void add(std::function<void()> job)
    {
        const std::lock_guard<std::mutex> lock(mutex_);
        jobs_.push_back(std::move(job));
        if (!thread_.joinable())
        {
            quit_ = false;
            thread_ = std::thread([this] { run(); });
        }
        wake_.notify_one();
    }
    // Finishes the job it is doing and forgets the others
    void stop()
    {
        {
            const std::lock_guard<std::mutex> lock(mutex_);
            quit_ = true;
            jobs_.clear();
        }
        wake_.notify_one();
        if (thread_.joinable())
            thread_.join();
    }

private:
    void run()
    {
        for (;;)
        {
            std::function<void()> job;
            {
                std::unique_lock<std::mutex> lock(mutex_);
                wake_.wait(lock, [this] { return quit_ || !jobs_.empty(); });
                if (quit_)
                    return;
                job = std::move(jobs_.front());
                jobs_.pop_front();
            }
            job();
        }
    }
    std::mutex mutex_;
    std::condition_variable wake_;
    std::deque<std::function<void()>> jobs_;
    std::thread thread_;
    bool quit_ = false;
#endif
};

struct Finished
{
    std::vector<ModelPtr> pieces;
    bool failed = false;
};
struct Shelf // broken models wait here for the game's thread
{
#if !defined(__EMSCRIPTEN__)
    std::mutex mutex;
#endif
    std::map<double, Finished> ready;
};
Shelf gShelf;
std::atomic<bool> gStop{false};
Worker gWorker; // last: it stops before what it uses goes

// ---------------------------------------------------------------------------------------------------------------------
// Arguments
// ---------------------------------------------------------------------------------------------------------------------

struct Range
{
    unsigned char* p = nullptr;
    std::size_t n = 0;
};
// `size` bytes of a buffer from `offset`; size < 0 = to its end
bool rangeOf(const GMBuffer& b, double offset, double size, Range& r)
{
    const auto total = static_cast<double>(b.length());
    if (!(offset >= 0) || offset > total || size != size)
        return bad(InvalidArgument, "the offset is outside the buffer") == Ok;
    const double n = size < 0 ? total - offset : size;
    if (n > total - offset)
        return bad(BufferTooSmall, "the buffer is too small: it has " + std::to_string(static_cast<std::uint64_t>(b.length())) + " bytes") == Ok;
    r.p = reinterpret_cast<unsigned char*>(const_cast<std::byte*>(reinterpret_cast<const std::byte*>(b.data()))) + static_cast<std::size_t>(offset);
    r.n = static_cast<std::size_t>(n);
    return true;
}
bool numbers(std::initializer_list<double> v)
{
    for (const double x : v)
        if (!std::isfinite(x))
            return bad(InvalidArgument, "an argument is no number") == Ok;
    return true;
}

ModelPtr modelOf(double v)
{
    const auto it = gModels.find(v);
    if (it != gModels.end())
        return it->second;
    bad(InvalidHandle, "no such model");
    return nullptr;
}
double keep(ModelPtr m)
{
    const double id = gNext++;
    gModels[id] = std::move(m);
    return id;
}
double keep(Solid&& s, const Inside& look)
{
    auto m = std::make_shared<Model>();
    m->solid = std::move(s);
    m->look = look;
    return keep(ModelPtr(std::move(m)));
}

struct Order // what __fracture_model_break wants
{
    PatternDef def;
    bool split = true;
    List<Vec> points; // of the game
};
constexpr double kMostPieces = 4096;

bool orderOf(const std::vector<double>& o, Order& r)
{
    for (const double v : o)
        if (!std::isfinite(v))
            return bad(InvalidArgument, "an option is no number") == Ok;
    if (o.size() >= 5 && o[0] == -1 && (o.size() - 2) % 3 == 0)
    {
        if (static_cast<double>(o.size() - 2) / 3 > kMostPieces)
            return bad(InvalidArgument, "at most 4096 points") == Ok;
        r.split = o[1] != 0;
        for (std::size_t i = 2; i < o.size(); i += 3)
            r.points.push_back({o[i], o[i + 1], o[i + 2]});
        return true;
    }
    if (o.size() != 11)
        return bad(InvalidArgument, "the options are wrong: use fracture_model_break") == Ok;
    if (o[0] != Even && o[0] != Impact && o[0] != Glass && o[0] != Bricks)
        return bad(InvalidArgument, "the pattern must be a FracturePattern") == Ok;
    if (!(o[1] >= 1 && o[1] <= kMostPieces))
        return bad(InvalidArgument, "count must be 1 to 4096") == Ok;
    if (!(o[9] > 0))
        return bad(InvalidArgument, "radius must be more than 0") == Ok;
    r.def.pattern = static_cast<int>(o[0]);
    r.def.count = static_cast<int>(o[1]);
    r.def.seed = static_cast<std::uint32_t>(static_cast<std::int64_t>(std::max(-9e15, std::min(9e15, o[2]))));
    r.def.at = {o[3], o[4], o[5]};
    r.def.way = {o[6], o[7], o[8]};
    r.def.radius = o[9];
    r.split = o[10] != 0;
    return true;
}
std::vector<ModelPtr> breakNow(const Model& m, const Order& o)
{
    std::vector<ModelPtr> out;
    for (Solid& s : shatter(m.solid, o.points.empty() ? makePoints(m.solid, o.def) : o.points, m.look, o.split, &gStop))
    {
        auto p = std::make_shared<Model>();
        p->solid = std::move(s);
        p->look = m.look;
        out.push_back(std::move(p));
    }
    return out;
}
bool shown(int tag, double part) { return part == 0 || (part == 1) == (tag == kOutside); }
bool partOk(double part) { return part == 0 || part == 1 || part == 2 || bad(InvalidArgument, "the part must be a FracturePart") == Ok; }

} // namespace

// ---------------------------------------------------------------------------------------------------------------------
// General
// ---------------------------------------------------------------------------------------------------------------------

std::string fracture_get_version() { return "GMFracture " GMFRACTURE_VERSION; }
bool fracture_is_ready() { return true; }
std::int32_t fracture_last_error_code() { return gErrorCode; }
std::string fracture_last_error() { return gError; }
std::int32_t fracture_get_model_count() { return static_cast<std::int32_t>(gModels.size()); }
void fracture_shutdown()
{
    gStop = true;
    gWorker.stop();
    gStop = false;
    gShelf.ready.clear();
    gModels.clear();
    gHeld = {};
    good();
}

// ---------------------------------------------------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------------------------------------------------

bool fracture_model_exists(double model) { return gModels.count(model) != 0; }
std::int32_t fracture_model_destroy(double model)
{
    if (!modelOf(model))
        return gErrorCode;
    gModels.erase(model);
    return good();
}
double fracture_model_copy(double model)
{
    const ModelPtr m = modelOf(model);
    return m ? good(keep(m)) : gErrorCode; // a changed model is a new one, so both can share it
}
std::optional<gm_structs::FractureInfo> fracture_model_get_info(double model)
{
    const ModelPtr m = modelOf(model);
    if (!m)
        return std::nullopt;
    std::optional<gm_structs::FractureInfo> r;
    careful([&] {
        const Measure q = measure(m->solid);
        gm_structs::FractureInfo o;
        o.triangles = static_cast<double>(m->solid.triangles());
        o.inside = static_cast<double>(m->solid.triangles() - q.outside);
        o.volume = q.volume;
        o.area = q.area;
        o.area_inside = q.areaInside;
        o.closed = q.closed;
        o.center = {q.centre.x, q.centre.y, q.centre.z};
        o.bounds = {q.low.x, q.low.y, q.low.z, q.high.x, q.high.y, q.high.z};
        r = o;
        return good();
    });
    return r;
}
std::int32_t fracture_model_transform(double model, const std::vector<double>& matrix)
{
    const ModelPtr m = modelOf(model);
    if (!m)
        return gErrorCode;
    if (matrix.size() != 16)
        return bad(InvalidArgument, "a matrix has 16 numbers: make it with matrix_build");
    return static_cast<std::int32_t>(careful([&] {
        auto n = std::make_shared<Model>(*m);
        if (!transform(n->solid, matrix.data()))
            return bad(InvalidArgument, "the matrix makes the model flat");
        for (const Vertex& v : n->solid.v)
            if (!std::isfinite(v.p[0]) || !std::isfinite(v.p[1]) || !std::isfinite(v.p[2]))
                return bad(InvalidArgument, "the matrix makes the model too large");
        gModels[model] = std::move(n);
        return good();
    }));
}
std::int32_t fracture_model_set_inside(double model, double colour, double texture)
{
    const ModelPtr m = modelOf(model);
    if (!m || !numbers({colour, texture}))
        return gErrorCode;
    return static_cast<std::int32_t>(careful([&] {
        auto n = std::make_shared<Model>(*m);
        n->look.colour = static_cast<std::uint32_t>(static_cast<std::int64_t>(std::max(0.0, std::min(16777215.0, colour)))) | 0xFF000000U;
        n->look.texture = texture;
        gModels[model] = std::move(n);
        return good();
    }));
}
bool fracture_model_contains(double model, double x, double y, double z)
{
    const ModelPtr m = modelOf(model);
    if (!m || !numbers({x, y, z}))
        return false;
    good();
    return contains(m->solid, {x, y, z});
}
std::vector<double> fracture_model_slice(double model, double x, double y, double z, double nx, double ny, double nz)
{
    const ModelPtr m = modelOf(model);
    if (!m || !numbers({x, y, z, nx, ny, nz}))
        return {};
    const double l = std::sqrt(nx * nx + ny * ny + nz * nz);
    if (!(l > 0) || !std::isfinite(l))
    {
        bad(InvalidArgument, "the direction has no length");
        return {};
    }
    std::vector<double> r;
    careful([&] {
        const Plane p{{nx / l, ny / l, nz / l}, (nx * x + ny * y + nz * z) / l}, q{{-nx / l, -ny / l, -nz / l}, -(nx * x + ny * y + nz * z) / l};
        Solid front, back;
        cut(m->solid, p, true, m->look, kInside, front);
        cut(m->solid, q, false, m->look, kInside, back);
        r = {front.tag.empty() ? 0.0 : keep(std::move(front), m->look), back.tag.empty() ? 0.0 : keep(std::move(back), m->look)};
        return good();
    });
    return r;
}
std::vector<double> fracture_model_separate(double model)
{
    const ModelPtr m = modelOf(model);
    if (!m)
        return {};
    std::vector<double> r;
    careful([&] {
        for (Solid& s : separate(m->solid))
            r.push_back(keep(std::move(s), m->look));
        return good();
    });
    return r;
}
std::vector<double> fracture_model_get_neighbours(double model)
{
    const ModelPtr m = modelOf(model);
    if (!m)
        return {};
    std::vector<double> r;
    for (const auto& [other, area] : m->solid.near)
    {
        r.push_back(other);
        r.push_back(static_cast<double>(area));
    }
    good();
    return r;
}
double fracture_model_get_size(double model, double part)
{
    const ModelPtr m = modelOf(model);
    if (!m || !partOk(part))
        return gErrorCode;
    return good(static_cast<double>(std::count_if(m->solid.tag.begin(), m->solid.tag.end(), [part](int t) { return shown(t, part); })) * 108.0);
}
std::int32_t fracture_model_write(double model, double part, double x, double y, double z, GMBuffer destination, double offset)
{
    const ModelPtr m = modelOf(model);
    if (!m || !partOk(part) || !numbers({x, y, z}))
        return gErrorCode;
    Range r;
    if (!rangeOf(destination, offset, fracture_model_get_size(model, part), r))
        return gErrorCode;
    unsigned char* p = r.p;
    const Solid& s = m->solid;
    for (std::size_t t = 0; t < s.tag.size(); t++)
        if (shown(s.tag[t], part))
            for (std::size_t i = 0; i < 3; i++, p += 36)
            {
                Vertex v = s.v[t * 3 + (s.flipped && i ? 3 - i : i)];
                v.p[0] = static_cast<float>(static_cast<double>(v.p[0]) - x);
                v.p[1] = static_cast<float>(static_cast<double>(v.p[1]) - y);
                v.p[2] = static_cast<float>(static_cast<double>(v.p[2]) - z);
                std::memcpy(p, &v, 36);
            }
    webWritten(r.p, r.n);
    return good();
}
double fracture_model_write_hull(double model, double most, double x, double y, double z, GMBuffer destination, double offset)
{
    const ModelPtr m = modelOf(model);
    if (!m || !numbers({x, y, z}))
        return gErrorCode;
    if (!(most >= 4 && most <= 256))
        return bad(InvalidArgument, "most must be 4 to 256");
    return careful([&]() -> double {
        const List<Vec> h = hullPoints(m->solid, static_cast<int>(most));
        Range r;
        if (!rangeOf(destination, offset, static_cast<double>(h.size() * 12), r))
            return gErrorCode;
        unsigned char* p = r.p;
        for (const Vec& v : h)
        {
            const float o[3] = {static_cast<float>(v.x - x), static_cast<float>(v.y - y), static_cast<float>(v.z - z)};
            std::memcpy(p, o, 12);
            p += 12;
        }
        webWritten(r.p, r.n);
        return good(static_cast<double>(h.size()));
    });
}

// ---------------------------------------------------------------------------------------------------------------------
// For GMFracture_Tools
// ---------------------------------------------------------------------------------------------------------------------

double __fracture_model_create(GMBuffer buffer, double offset, double count, const std::vector<double>& layout)
{
    if (layout.size() != 5 || !(layout[0] >= 12 && layout[0] <= 1024) || !(layout[1] >= 0))
        return bad(InvalidArgument, "the layout is wrong: [bytes of a corner, place, normal, colour, texture]");
    const double sizes[5] = {0, 12, 12, 4, 8};
    for (std::size_t i = 1; i < 5; i++)
        if (layout[i] != std::floor(layout[i]) || layout[i] < -1 || (layout[i] >= 0 && layout[i] + sizes[i] > layout[0]))
            return bad(InvalidArgument, "the layout is wrong: a part is outside the corner");
    if (!(count >= 3 && count <= 30000000) || std::fmod(count, 3) != 0)
        return bad(InvalidArgument, "the number of corners must be a multiple of 3, and at least 3");
    Range r;
    if (!rangeOf(buffer, offset, count * layout[0], r))
        return gErrorCode;
    webReading(r.p, r.n);
    return careful([&]() -> double {
        auto m = std::make_shared<Model>();
        Solid& s = m->solid;
        const auto n = static_cast<std::size_t>(count), stride = static_cast<std::size_t>(layout[0]);
        s.v.resize(n);
        s.tag.assign(n / 3, kOutside);
        for (std::size_t i = 0; i < n; i++)
        {
            const unsigned char* p = r.p + i * stride;
            Vertex& v = s.v[i];
            std::memcpy(v.p, p + static_cast<std::size_t>(layout[1]), 12);
            if (layout[2] >= 0)
                std::memcpy(v.n, p + static_cast<std::size_t>(layout[2]), 12);
            if (layout[3] >= 0)
                std::memcpy(&v.colour, p + static_cast<std::size_t>(layout[3]), 4);
            if (layout[4] >= 0)
                std::memcpy(v.uv, p + static_cast<std::size_t>(layout[4]), 8);
            for (int k = 0; k < 3; k++)
                if (!std::isfinite(v.p[k]) || !std::isfinite(v.n[k]) || !std::isfinite(v.uv[k % 2]))
                    return bad(InvalidData, "corner " + std::to_string(i) + " is no number: is the layout right?");
        }
        prepare(s);
        if (s.tag.empty())
            return bad(InvalidData, "all triangles are flat: is the layout right?");
        if (layout[2] < 0) // flat normals
            for (std::size_t t = 0; t < s.tag.size(); t++)
            {
                Vertex* v = &s.v[t * 3];
                double a[3], b[3];
                for (int k = 0; k < 3; k++)
                {
                    a[k] = static_cast<double>(v[1].p[k]) - static_cast<double>(v[0].p[k]);
                    b[k] = static_cast<double>(v[2].p[k]) - static_cast<double>(v[0].p[k]);
                }
                const double c[3] = {a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]};
                const double l = std::sqrt(c[0] * c[0] + c[1] * c[1] + c[2] * c[2]);
                for (int i = 0; i < 3; i++)
                    for (int k = 0; k < 3; k++)
                        v[i].n[k] = l > 0 ? static_cast<float>(c[k] / l) : k == 2 ? 1.0F : 0.0F;
            }
        return good(keep(std::move(m)));
    });
}

std::vector<double> __fracture_model_break(double model, const std::vector<double>& options)
{
    const ModelPtr m = modelOf(model);
    Order o;
    if (!m || !orderOf(options, o))
        return {};
    std::vector<double> r;
    careful([&] {
        for (ModelPtr& p : breakNow(*m, o))
            r.push_back(keep(std::move(p)));
        return good();
    });
    return r;
}
double __fracture_model_break_async(double model, const std::vector<double>& options, const GMFunction& callback)
{
    const ModelPtr m = modelOf(model);
    Order o;
    if (!m || !orderOf(options, o))
        return gErrorCode;
    return careful([&] {
        const double job = gNext++;
        gWorker.add([m, o, callback, job] {
            Finished f;
#if defined(__cpp_exceptions) || defined(_CPPUNWIND)
            try
            {
                f.pieces = breakNow(*m, o);
            }
            catch (const std::exception&)
            {
                f.pieces.clear();
                f.failed = true;
            }
#else
            f.pieces = breakNow(*m, o);
#endif
            if (gStop)
                return;
            const bool failed = f.failed;
            {
#if !defined(__EMSCRIPTEN__)
                const std::lock_guard<std::mutex> lock(gShelf.mutex);
#endif
                gShelf.ready[job] = std::move(f);
            }
            callback.call(job, static_cast<double>(failed ? OutOfMemory : Ok));
        });
        return good(job);
    });
}
std::vector<double> __fracture_job_take(double job)
{
    Finished f;
    {
#if !defined(__EMSCRIPTEN__)
        const std::lock_guard<std::mutex> lock(gShelf.mutex);
#endif
        const auto it = gShelf.ready.find(job);
        if (it == gShelf.ready.end())
        {
            bad(InvalidHandle, "no such job");
            return {};
        }
        f = std::move(it->second);
        gShelf.ready.erase(it);
    }
    if (f.failed)
    {
        bad(OutOfMemory, "not enough memory");
        return {};
    }
    std::vector<double> r;
    for (ModelPtr& p : f.pieces)
        r.push_back(keep(std::move(p)));
    good();
    return r;
}

double __fracture_hold_file(const std::vector<double>& models)
{
    return careful([&]() -> double {
        List<const Solid*> list;
        for (const double v : models)
        {
            const ModelPtr m = modelOf(v);
            if (!m)
                return gErrorCode;
            list.push_back(&m->solid); // gModels keeps it
        }
        // neighbours outside of the list can't be found again
        for (const Solid* s : list)
            for (const auto& o : s->near)
                if (o.first >= static_cast<int>(list.size()))
                    return bad(InvalidArgument, "save all pieces of a break together, in the same order");
        gHeld = writeSolids(list);
        return good(static_cast<double>(gHeld.size()));
    });
}
std::int32_t __fracture_held_read(GMBuffer destination, double offset)
{
    Range r;
    if (!rangeOf(destination, offset, static_cast<double>(gHeld.size()), r))
        return gErrorCode;
    std::memcpy(r.p, gHeld.data(), gHeld.size());
    webWritten(r.p, gHeld.size());
    gHeld = {};
    return good();
}
std::vector<double> __fracture_read_file(GMBuffer buffer, double offset, double size)
{
    Range r;
    if (!rangeOf(buffer, offset, size, r))
        return {};
    webReading(r.p, r.n);
    std::vector<double> o;
    careful([&]() -> double {
        List<Solid> list;
        if (!readSolids(r.p, r.n, list))
            return bad(InvalidData, "this is no file of fracture_save, or it is damaged");
        for (Solid& s : list)
            o.push_back(keep(std::move(s), Inside{}));
        return good();
    });
    return o;
}
