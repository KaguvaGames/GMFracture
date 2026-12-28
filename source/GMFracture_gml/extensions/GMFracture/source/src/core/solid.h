// GMFracture: solids of triangles that can be cut. No GameMaker in here: tests/core.cpp runs it alone.
#pragma once
#include <atomic>
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <functional>
#include <map>
#include <new>
#include <string>
#include <utility>
#include <vector>

namespace gmfracture
{

// Memory straight from the system. GameMaker's runners replace C++'s `new` for the whole program, on macOS with one lock around it: many
// threads that ask for memory then wait for each other, and a break takes 20 times longer
template <typename T> struct Own
{
    using value_type = T;
    Own() = default;
    template <typename U> Own(const Own<U>&) {} // NOLINT: containers need it like this
    T* allocate(std::size_t n)
    {
        void* p = n <= static_cast<std::size_t>(-1) / sizeof(T) ? std::malloc(n * sizeof(T)) : nullptr;
        if (!p)
        {
#if defined(__EMSCRIPTEN__)
            std::abort();
#else
            throw std::bad_alloc();
#endif
        }
        return static_cast<T*>(p);
    }
    void deallocate(T* p, std::size_t) { std::free(p); }
    template <typename U> bool operator==(const Own<U>&) const { return true; }
    template <typename U> bool operator!=(const Own<U>&) const { return false; }
};
template <typename T> using List = std::vector<T, Own<T>>;
template <typename K, typename V> using Map = std::map<K, V, std::less<K>, Own<std::pair<const K, V>>>;

enum Code
{
    Ok = 0,
    InvalidHandle = -1,
    InvalidArgument = -2,
    OutOfMemory = -3,
    BufferTooSmall = -4,
    InvalidData = -5,
    NothingLeft = -6,
    Stopped = -7
};

struct Vec
{
    double x = 0, y = 0, z = 0;
};

struct Vertex // the bytes of fracture_vertex_format
{
    float p[3]{};
    float n[3]{};
    std::uint32_t colour = 0xFFFFFFFFU;
    float uv[2]{};
};

// Which triangles are surfaces of a cut
constexpr int kOutside = -1, kInside = -2; // 0 and more, only while it is being broken: cut towards that site

struct Solid
{
    List<Vertex> v;  // 3 for each triangle, counter-clockwise from outside
    List<int> tag;   // one for each triangle
    bool flipped = false;   // it came with its triangles the other way round, and goes back so
    List<std::pair<int, float>> near; // after breaking: other pieces and the area between
    std::size_t triangles() const { return tag.size(); }
};

struct Plane // n * p = d
{
    Vec n;
    double d = 0;
};

struct Inside // the look of cut surfaces
{
    std::uint32_t colour = 0xFFFFFFFFU;
    double texture = 1; // texture coordinates for each unit of length
};

struct Measure
{
    double volume = 0;
    Vec centre;
    Vec low, high;
    double area = 0, areaInside = 0;
    std::size_t outside = 0; // triangles
    bool closed = false;     // every edge has its other side
};

Measure measure(const Solid& s);

// Joins corners that are nearly in the same place, drops triangles without area, and turns it right side out
void prepare(Solid& s);

// Keeps the part where n * p >= d and closes it. zeroIn: points on the plane belong to this side. Give the other side the opposite plane and value
bool cut(const Solid& s, const Plane& plane, bool zeroIn, const Inside& look, int tag, Solid& out);

// The parts that do not touch each other
List<Solid> separate(const Solid& s);

// One piece for each point (those that have no part of the solid are left out). split: parts that do not touch become pieces of their own
List<Solid> shatter(const Solid& s, const List<Vec>& points, const Inside& look, bool split, const std::atomic<bool>* stop = nullptr);

enum Pattern
{
    Even = 0,   // everywhere
    Impact = 1, // small ones at a point, larger ones farther away
    Glass = 2,  // rings and rays around a point
    Bricks = 3
};
struct PatternDef
{
    int pattern = Even, count = 20;
    std::uint32_t seed = 1;
    Vec at, way{0, 0, 1};
    double radius = 1;
};
List<Vec> makePoints(const Solid& s, const PatternDef& def);

bool contains(const Solid& s, const Vec& p);

// At most `most` corners that span nearly the same room as the whole: for physics
List<Vec> hullPoints(const Solid& s, int most);

// Pieces in a file: with their looks, sides and neighbours
List<unsigned char> writeSolids(const List<const Solid*>& list);
bool readSolids(const unsigned char* p, std::size_t n, List<Solid>& out);

// matrix of 16 numbers as in GameMaker
bool transform(Solid& s, const double* m);

} // namespace gmfracture
