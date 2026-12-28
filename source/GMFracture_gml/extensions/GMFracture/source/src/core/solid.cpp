#include "solid.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <limits>
#include <map>
#include <unordered_map>
#if !defined(__EMSCRIPTEN__)
#include <new>
#include <stdexcept>
#include <thread>
#endif

namespace gmfracture
{
namespace
{

double dot(const Vec& a, const Vec& b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
Vec cross(const Vec& a, const Vec& b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
Vec operator-(const Vec& a, const Vec& b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
Vec operator+(const Vec& a, const Vec& b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
Vec operator*(const Vec& a, double k) { return {a.x * k, a.y * k, a.z * k}; }
double length(const Vec& a) { return std::sqrt(dot(a, a)); }
Vec unit(const Vec& a)
{
    const double l = length(a);
    return l > 0 ? a * (1 / l) : Vec{0, 0, 1};
}
Vec at(const Vertex& v) { return {v.p[0], v.p[1], v.p[2]}; }

// A place, exactly: cuts give the same bits to both triangles of an edge, so that no tolerance is needed
struct Key
{
    std::uint32_t a[3];
    bool operator==(const Key& o) const { return a[0] == o.a[0] && a[1] == o.a[1] && a[2] == o.a[2]; }
};
struct KeyHash
{
    std::size_t operator()(const Key& k) const
    {
        std::uint64_t h = k.a[0] * 0x9E3779B97F4A7C15ULL;
        h = (h ^ (h >> 29) ^ k.a[1]) * 0xBF58476D1CE4E5B9ULL;
        h = (h ^ (h >> 32) ^ k.a[2]) * 0x94D049BB133111EBULL;
        return static_cast<std::size_t>(h ^ (h >> 31));
    }
};
Key keyOf(const float* p)
{
    Key k;
    for (int i = 0; i < 3; i++)
    {
        const float v = p[i] + 0.0F; // -0 is 0
        std::memcpy(&k.a[i], &v, 4);
    }
    return k;
}
std::size_t hashOf(const Key& k) { return KeyHash()(k); }
std::size_t hashOf(std::uint64_t v)
{
    v *= 0x9E3779B97F4A7C15ULL;
    return static_cast<std::size_t>(v ^ (v >> 32));
}
// A map in one piece of memory. One request for each entry, from many threads, made the whole 20 times slower inside GameMaker
template <typename K> class Table
{
public:
    explicit Table(std::size_t expected = 16) { resize(expected); }
    void clear()
    {
        std::fill(slots_.begin(), slots_.end(), -1);
        entries_.clear();
    }
    // the value of k, and whether it is new: then it is `fresh`
    std::pair<int*, bool> add(const K& k, int fresh)
    {
        if ((entries_.size() + 1) * 2 > slots_.size())
            resize(slots_.size());
        std::size_t i = hashOf(k) & (slots_.size() - 1);
        for (; slots_[i] >= 0; i = (i + 1) & (slots_.size() - 1))
            if (entries_[static_cast<std::size_t>(slots_[i])].first == k)
                return {&entries_[static_cast<std::size_t>(slots_[i])].second, false};
        slots_[i] = static_cast<int>(entries_.size());
        entries_.emplace_back(k, fresh);
        return {&entries_.back().second, true};
    }
    int* find(const K& k)
    {
        for (std::size_t i = hashOf(k) & (slots_.size() - 1); slots_[i] >= 0; i = (i + 1) & (slots_.size() - 1))
            if (entries_[static_cast<std::size_t>(slots_[i])].first == k)
                return &entries_[static_cast<std::size_t>(slots_[i])].second;
        return nullptr;
    }
    std::size_t size() const { return entries_.size(); }
    const List<std::pair<K, int>>& entries() const { return entries_; }

private:
    void resize(std::size_t expected)
    {
        std::size_t n = 32;
        while (n < expected * 2)
            n *= 2;
        slots_.assign(n, -1);
        for (std::size_t e = 0; e < entries_.size(); e++)
        {
            std::size_t i = hashOf(entries_[e].first) & (n - 1);
            while (slots_[i] >= 0)
                i = (i + 1) & (n - 1);
            slots_[i] = static_cast<int>(e);
        }
    }
    List<int> slots_;
    List<std::pair<K, int>> entries_;
};
bool same(const float* a, const float* b) { return a[0] == b[0] && a[1] == b[1] && a[2] == b[2]; }

struct Random // the same numbers on every platform
{
    std::uint64_t s;
    explicit Random(std::uint32_t seed) : s(seed * 0x9E3779B97F4A7C15ULL + 0x1234567) { next(); }
    double next()
    {
        s ^= s << 13;
        s ^= s >> 7;
        s ^= s << 17;
        return static_cast<double>((s * 0x2545F4914F6CDD1DULL) >> 11) / 9007199254740992.0;
    }
    double between(double a, double b) { return a + (b - a) * next(); }
};

std::uint32_t mixColour(std::uint32_t a, std::uint32_t b, double t)
{
    if (a == b)
        return a;
    std::uint32_t o = 0;
    for (int i = 0; i < 32; i += 8)
    {
        const double x = (a >> i) & 255U, y = (b >> i) & 255U;
        o |= static_cast<std::uint32_t>(x + (y - x) * t + 0.5) << i;
    }
    return o;
}

// Where the edge a-b goes through the plane. The same bits whichever way round it is asked
Vertex crossing(const Vertex& a, double da, const Vertex& b, double db)
{
    if (da == 0)
        return a;
    if (db == 0)
        return b;
    if (std::lexicographical_compare(b.p, b.p + 3, a.p, a.p + 3))
        return crossing(b, db, a, da);
    const double t = da / (da - db);
    const auto f = static_cast<float>(t);
    Vertex o;
    for (int i = 0; i < 3; i++)
    {
        o.p[i] = static_cast<float>(static_cast<double>(a.p[i]) + (static_cast<double>(b.p[i]) - static_cast<double>(a.p[i])) * t) + 0.0F;
        o.n[i] = a.n[i] + (b.n[i] - a.n[i]) * f;
    }
    const float l = std::sqrt(o.n[0] * o.n[0] + o.n[1] * o.n[1] + o.n[2] * o.n[2]);
    if (l > 0)
        for (float& n : o.n)
            n /= l;
    for (int i = 0; i < 2; i++)
        o.uv[i] = a.uv[i] + (b.uv[i] - a.uv[i]) * f;
    o.colour = mixColour(a.colour, b.colour, t);
    return o;
}

// ---------------------------------------------------------------------------------------------------------------------
// Closing a cut: outlines on a plane, some of them holes, filled with triangles that use every point (a point left out would open the
// solid for the next cut)
// ---------------------------------------------------------------------------------------------------------------------

struct Flat
{
    double x, y;
    int id; // of the point
};
using Loop = List<Flat>;

double turn(const Flat& a, const Flat& b, const Flat& c) { return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x); }
double areaOf(const Loop& l)
{
    double a = 0;
    for (std::size_t i = 0, j = l.size() - 1; i < l.size(); j = i++)
        a += (l[j].x - l[0].x) * (l[i].y - l[0].y) - (l[i].x - l[0].x) * (l[j].y - l[0].y);
    return a / 2;
}
bool holds(const Loop& l, const Flat& p)
{
    bool in = false;
    for (std::size_t i = 0, j = l.size() - 1; i < l.size(); j = i++)
        if ((l[i].y > p.y) != (l[j].y > p.y) && p.x < (l[j].x - l[i].x) * (p.y - l[i].y) / (l[j].y - l[i].y) + l[i].x)
            in = !in;
    return in;
}
bool cross2(const Flat& a, const Flat& b, const Flat& c, const Flat& d)
{
    if (a.id == c.id || a.id == d.id || b.id == c.id || b.id == d.id)
        return false;
    const double p = turn(a, b, c), q = turn(a, b, d), r = turn(c, d, a), s = turn(c, d, b);
    return ((p >= 0 && q <= 0) || (p <= 0 && q >= 0)) && ((r >= 0 && s <= 0) || (r <= 0 && s >= 0));
}

// Joins a hole to its outline with a bridge
void bridge(Loop& outer, const Loop& hole, const List<const Loop*>& others)
{
    std::size_t h = 0;
    for (std::size_t i = 1; i < hole.size(); i++)
        if (hole[i].x > hole[h].x)
            h = i;
    List<std::pair<double, std::size_t>> way;
    way.reserve(outer.size());
    for (std::size_t i = 0; i < outer.size(); i++)
    {
        const double x = outer[i].x - hole[h].x, y = outer[i].y - hole[h].y;
        way.emplace_back(x * x + y * y, i);
    }
    std::sort(way.begin(), way.end());
    std::size_t best = way[0].second;
    const auto blocked = [&](const Flat& a, const Flat& b, const Loop& l) {
        for (std::size_t i = 0, j = l.size() - 1; i < l.size(); j = i++)
            if (cross2(a, b, l[j], l[i]))
                return true;
        return false;
    };
    for (const auto& w : way)
    {
        const std::size_t o = w.second, n = outer.size();
        // the bridge must leave the outline into its inside
        const Flat &a = outer[(o + n - 1) % n], &b = outer[o], &c = outer[(o + 1) % n];
        const bool in = turn(a, b, c) > 0 ? turn(b, c, hole[h]) > 0 && turn(a, b, hole[h]) > 0 : turn(b, c, hole[h]) > 0 || turn(a, b, hole[h]) > 0;
        if (!in || blocked(b, hole[h], outer) || blocked(b, hole[h], hole))
            continue;
        bool free = true;
        for (const Loop* l : others)
            free = free && !blocked(b, hole[h], *l);
        if (free)
        {
            best = o;
            break;
        }
    }
    Loop all;
    all.reserve(outer.size() + hole.size() + 2);
    all.insert(all.end(), outer.begin(), outer.begin() + static_cast<std::ptrdiff_t>(best) + 1);
    for (std::size_t i = 0; i <= hole.size(); i++)
        all.push_back(hole[(h + i) % hole.size()]);
    all.insert(all.end(), outer.begin() + static_cast<std::ptrdiff_t>(best), outer.end());
    outer = std::move(all);
}

void fill(const Loop& l, List<int>& out)
{
    const std::size_t n = l.size();
    if (n < 3)
        return;
    List<std::size_t> next(n), last(n);
    for (std::size_t i = 0; i < n; i++)
    {
        next[i] = (i + 1) % n;
        last[i] = (i + n - 1) % n;
    }
    std::size_t left = n, i = 0, tried = 0;
    // 0: a clean ear. More: about the area that would be covered wrongly. Rounding makes outlines cross themselves by a hair, so that
    // sometimes no ear is clean, and then the least wrong one goes
    const auto harm = [&](std::size_t b, bool only) {
        const std::size_t a = last[b], c = next[b];
        const double t = turn(l[a], l[b], l[c]);
        if (t <= 0)
            return only ? 1.0 : -t;
        double worst = 0;
        for (std::size_t k = next[c]; k != a; k = next[k])
        {
            const Flat& p = l[k];
            if (p.id == l[a].id || p.id == l[b].id || p.id == l[c].id)
                continue;
            const double in = std::min(turn(l[a], l[b], p), std::min(turn(l[b], l[c], p), turn(l[c], l[a], p)));
            if (in >= 0)
            {
                if (only)
                    return 1.0;
                worst = std::max(worst, in);
            }
        }
        return worst;
    };
    while (left > 3)
    {
        if (harm(i, true) > 0)
        {
            i = next[i];
            if (++tried < left)
                continue;
            double least = std::numeric_limits<double>::max();
            std::size_t best = i;
            for (std::size_t k = 0; k < left && least > 0; k++, i = next[i])
            {
                const double h = harm(i, false);
                if (h < least)
                {
                    least = h;
                    best = i;
                }
            }
            i = best;
        }
        const std::size_t a = last[i], c = next[i];
        out.push_back(l[a].id);
        out.push_back(l[i].id);
        out.push_back(l[c].id);
        next[a] = c;
        last[c] = a;
        left--;
        tried = 0;
        i = next[c]; // skips one: rounder triangles
    }
    out.push_back(l[last[i]].id);
    out.push_back(l[i].id);
    out.push_back(l[next[i]].id);
}

struct Segment
{
    int from, to;
};

void closeCut(const List<Vertex>& points, const List<Segment>& segments, const Vec& n, const Inside& look, int tag, Solid& out)
{
    // chains of segments
    const int count = static_cast<int>(points.size());
    List<int> head(static_cast<std::size_t>(count), -1), follow(segments.size(), -1);
    for (std::size_t i = segments.size(); i-- > 0;)
    {
        follow[i] = head[static_cast<std::size_t>(segments[i].from)];
        head[static_cast<std::size_t>(segments[i].from)] = static_cast<int>(i);
    }
    const Vec u = unit(std::fabs(n.x) < 0.7 ? cross(n, {1, 0, 0}) : cross(n, {0, 1, 0})), v = cross(n, u);
    const auto flat = [&](int id) {
        const Vec p = at(points[static_cast<std::size_t>(id)]);
        return Flat{dot(p, u), dot(p, v), id};
    };
    List<char> used(segments.size(), 0);
    List<Loop> rings, holes;
    for (std::size_t s = 0; s < segments.size(); s++)
    {
        if (used[s])
            continue;
        Loop l;
        List<int> where(1, segments[s].from);
        int now = static_cast<int>(s);
        for (std::size_t steps = 0; steps <= segments.size() && now >= 0; steps++)
        {
            used[static_cast<std::size_t>(now)] = 1;
            l.push_back(flat(segments[static_cast<std::size_t>(now)].from));
            const int to = segments[static_cast<std::size_t>(now)].to;
            if (to == segments[s].from)
                break;
            now = head[static_cast<std::size_t>(to)];
            while (now >= 0 && used[static_cast<std::size_t>(now)])
                now = follow[static_cast<std::size_t>(now)];
            if (now < 0) // the solid was open: the line ends here, and is closed straight
                l.push_back(flat(to));
        }
        if (l.size() < 3)
            continue;
        const double a = areaOf(l);
        (a >= 0 ? rings : holes).push_back(std::move(l));
    }
    // every hole to the smallest ring around it
    List<List<const Loop*>> of(rings.size());
    List<const Loop*> alone;
    List<double> sizes;
    for (const Loop& r : rings)
        sizes.push_back(areaOf(r));
    for (const Loop& h : holes)
    {
        std::size_t best = rings.size();
        for (std::size_t r = 0; r < rings.size(); r++)
        {
            std::size_t in = 0; // points can touch the ring: most of them decide
            const std::size_t step = std::max<std::size_t>(1, h.size() / 9);
            std::size_t asked = 0;
            for (std::size_t i = 0; i < h.size(); i += step, asked++)
                in += holds(rings[r], h[i]);
            if (in * 2 > asked && (best == rings.size() || sizes[r] < sizes[best]))
                best = r;
        }
        if (best < rings.size())
            of[best].push_back(&h);
        else
            alone.push_back(&h); // a sliver whose area rounding made negative
    }
    List<int> ids;
    for (std::size_t r = 0; r < rings.size(); r++)
    {
        auto& list = of[r];
        const auto right = [](const Loop* l) {
            double x = -std::numeric_limits<double>::max();
            for (const Flat& p : *l)
                x = std::max(x, p.x);
            return x;
        };
        std::sort(list.begin(), list.end(), [&](const Loop* a, const Loop* b) { return right(a) > right(b); });
        while (!list.empty())
        {
            const Loop* h = list.front();
            list.erase(list.begin());
            bridge(rings[r], *h, list);
        }
        fill(rings[r], ids);
    }
    for (const Loop* l : alone)
        fill(*l, ids);
    for (std::size_t i = 0; i + 2 < ids.size(); i += 3)
    {
        if (ids[i] == ids[i + 1] || ids[i + 1] == ids[i + 2] || ids[i + 2] == ids[i])
            continue;
        for (std::size_t k = 0; k < 3; k++)
        {
            Vertex w = points[static_cast<std::size_t>(ids[i + k])];
            w.n[0] = static_cast<float>(n.x);
            w.n[1] = static_cast<float>(n.y);
            w.n[2] = static_cast<float>(n.z);
            const Vec p = at(w);
            w.uv[0] = static_cast<float>(dot(p, u) * look.texture);
            w.uv[1] = static_cast<float>(dot(p, v) * look.texture);
            w.colour = look.colour;
            out.v.push_back(w);
        }
        out.tag.push_back(tag);
    }
}

void addTriangle(Solid& o, const Vertex& a, const Vertex& b, const Vertex& c, int tag)
{
    if (same(a.p, b.p) || same(b.p, c.p) || same(c.p, a.p))
        return;
    o.v.push_back(a);
    o.v.push_back(b);
    o.v.push_back(c);
    o.tag.push_back(tag);
}

// Each cut splits the filled faces of the cuts before it. This makes every face new from its outline, without the points that are
// only on the line between two such faces
void tidy(Solid& s, const Inside& look)
{
    List<Vertex> points;
    Table<Key> ids(s.v.size() / 4);
    List<int> id(s.v.size());
    for (std::size_t i = 0; i < s.v.size(); i++)
    {
        const auto r = ids.add(keyOf(s.v[i].p), static_cast<int>(points.size()));
        if (r.second)
            points.push_back(s.v[i]);
        id[i] = *r.first;
    }
    struct Face
    {
        List<Segment> outline;
        Vec n;
    };
    Map<int, Face> faces;
    Table<std::uint64_t> edges; // directed, inside of one face
    const auto edge = [](int a, int b) { return static_cast<std::uint64_t>(static_cast<std::uint32_t>(a)) << 32 | static_cast<std::uint32_t>(b); };
    Map<int, List<std::size_t>> of;
    Solid o;
    o.flipped = s.flipped;
    o.near = s.near;
    for (std::size_t t = 0; t < s.tag.size(); t++)
        if (s.tag[t] >= 0)
            of[s.tag[t]].push_back(t);
        else
        {
            o.v.insert(o.v.end(), &s.v[t * 3], &s.v[t * 3] + 3);
            o.tag.push_back(s.tag[t]);
        }
    // for each point: its two faces, or -1 when it must stay; and how often outlines go through it
    List<std::pair<int, int>> two(points.size(), {-2, -2});
    List<int> through(points.size(), 0);
    for (std::size_t t = 0; t < s.tag.size(); t++)
        for (std::size_t i = 0; i < 3; i++)
        {
            auto& w = two[static_cast<std::size_t>(id[t * 3 + i])];
            const int g = s.tag[t];
            if (g < 0)
                w = {-1, -1};
            else if (w.first == -1 || w.first == g || w.second == g)
                continue;
            else if (w.first == -2)
                w.first = g;
            else if (w.second == -2)
                w.second = g;
            else
                w = {-1, -1};
        }
    for (const auto& [g, list] : of)
    {
        edges.clear();
        for (const std::size_t t : list)
            for (std::size_t i = 0; i < 3; i++)
                ++*edges.add(edge(id[t * 3 + i], id[t * 3 + (i + 1) % 3]), 0).first;
        Face& f = faces[g];
        f.n = {s.v[list[0] * 3].n[0], s.v[list[0] * 3].n[1], s.v[list[0] * 3].n[2]};
        for (const std::size_t t : list)
            for (std::size_t i = 0; i < 3; i++)
            {
                const int a = id[t * 3 + i], b = id[t * 3 + (i + 1) % 3];
                int* back = edges.find(edge(b, a));
                if (back && *back > 0)
                {
                    --*back;
                    continue;
                }
                f.outline.push_back({a, b});
                through[static_cast<std::size_t>(a)]++;
            }
    }
    List<int> next(points.size(), 0);
    for (auto& [g, f] : faces)
    {
        for (const Segment& e : f.outline)
            next[static_cast<std::size_t>(e.from)] = e.to; // only asked for points with one way through
        const auto drop = [&](int p) {
            const auto& w = two[static_cast<std::size_t>(p)];
            return w.first >= 0 && w.second >= 0 && through[static_cast<std::size_t>(p)] == 2;
        };
        List<Segment> line;
        for (Segment e : f.outline)
        {
            if (drop(e.from))
                continue;
            for (std::size_t k = 0; k < f.outline.size() && drop(e.to); k++)
                e.to = next[static_cast<std::size_t>(e.to)];
            if (e.from != e.to)
                line.push_back(e);
        }
        closeCut(points, line, f.n, look, g, o);
    }
    s = std::move(o);
}

} // namespace

bool cut(const Solid& s, const Plane& plane, bool zeroIn, const Inside& look, int tag, Solid& out)
{
    out.v.clear();
    out.tag.clear();
    out.near.clear();
    out.flipped = s.flipped;
    List<Vertex> points;
    List<Segment> segments;
    Table<Key> ids;
    const auto idOf = [&](const Vertex& v) {
        const auto r = ids.add(keyOf(v.p), static_cast<int>(points.size()));
        if (r.second)
            points.push_back(v);
        return *r.first;
    };
    for (std::size_t t = 0; t < s.tag.size(); t++)
    {
        const Vertex* v = &s.v[t * 3];
        double d[3];
        bool in[3];
        int n = 0;
        for (int i = 0; i < 3; i++)
        {
            d[i] = plane.n.x * static_cast<double>(v[i].p[0]) + plane.n.y * static_cast<double>(v[i].p[1]) + plane.n.z * static_cast<double>(v[i].p[2]) - plane.d;
            in[i] = d[i] > 0 || (zeroIn && d[i] == 0);
            n += in[i];
        }
        if (n == 0)
            continue;
        if (n == 3)
        {
            out.v.insert(out.v.end(), v, v + 3);
            out.tag.push_back(s.tag[t]);
            continue;
        }
        // the corner that is alone on its side
        const int k = n == 1 ? (in[0] ? 0 : in[1] ? 1 : 2) : (!in[0] ? 0 : !in[1] ? 1 : 2), k1 = (k + 1) % 3, k2 = (k + 2) % 3;
        const Vertex p = crossing(v[k], d[k], v[k1], d[k1]), q = crossing(v[k], d[k], v[k2], d[k2]);
        int from, to; // the edge of the filling
        if (n == 1)
        {
            addTriangle(out, v[k], p, q, s.tag[t]);
            from = idOf(q);
            to = idOf(p);
        }
        else
        {
            addTriangle(out, p, v[k1], v[k2], s.tag[t]);
            addTriangle(out, p, v[k2], q, s.tag[t]);
            from = idOf(p);
            to = idOf(q);
        }
        if (from != to)
            segments.push_back({from, to});
    }
    if (!segments.empty())
        closeCut(points, segments, plane.n * -1.0, look, tag, out);
    return !out.tag.empty();
}

Measure measure(const Solid& s)
{
    Measure m;
    if (s.tag.empty())
        return m;
    const Vec zero = at(s.v[0]);
    m.low = m.high = zero;
    Vec sum;
    Table<Key> ids(s.v.size() / 4);
    Table<std::uint64_t> edges(s.v.size() / 2);
    for (std::size_t t = 0; t < s.tag.size(); t++)
    {
        Vec p[3];
        std::uint64_t id[3];
        for (std::size_t i = 0; i < 3; i++)
        {
            const Vertex& v = s.v[t * 3 + i];
            p[i] = at(v);
            m.low = {std::min(m.low.x, p[i].x), std::min(m.low.y, p[i].y), std::min(m.low.z, p[i].z)};
            m.high = {std::max(m.high.x, p[i].x), std::max(m.high.y, p[i].y), std::max(m.high.z, p[i].z)};
            p[i] = p[i] - zero;
            id[i] = static_cast<std::uint64_t>(*ids.add(keyOf(v.p), static_cast<int>(ids.size())).first);
        }
        const Vec c = cross(p[1] - p[0], p[2] - p[0]);
        const double area = length(c) / 2, volume = dot(p[0], cross(p[1], p[2])) / 6;
        m.area += area;
        if (s.tag[t] == kOutside)
            m.outside++;
        else
            m.areaInside += area;
        m.volume += volume;
        sum = sum + (p[0] + p[1] + p[2]) * (volume / 4);
        for (int i = 0; i < 3; i++)
        {
            const std::uint64_t a = id[i], b = id[(i + 1) % 3];
            *edges.add(a < b ? a << 32 | b : b << 32 | a, 0).first += a < b ? 1 : -1;
        }
    }
    m.closed = std::all_of(edges.entries().begin(), edges.entries().end(), [](const auto& e) { return e.second == 0; });
    const Vec middle = (m.low + m.high) * 0.5;
    const Vec size = m.high - m.low;
    if (m.volume > 1e-9 * size.x * size.y * size.z && m.volume > 0)
        m.centre = sum * (1 / m.volume) + zero;
    else
        m.centre = middle;
    // open solids can give anything
    if (m.centre.x < m.low.x || m.centre.y < m.low.y || m.centre.z < m.low.z || m.centre.x > m.high.x || m.centre.y > m.high.y || m.centre.z > m.high.z)
        m.centre = middle;
    return m;
}

void prepare(Solid& s)
{
    if (s.v.empty())
        return;
    double size = 0;
    for (const Vertex& v : s.v)
        for (int i = 0; i < 3; i++)
            size = std::max(size, static_cast<double>(std::fabs(v.p[i] - s.v[0].p[i])));
    // corners closer than a millionth of the whole become one
    const double e = std::max(size * 1e-6, 1e-30);
    std::unordered_map<Key, List<std::size_t>, KeyHash> cells;
    std::unordered_map<Key, std::size_t, KeyHash> done;
    List<Vertex> first;
    for (Vertex& v : s.v)
    {
        const auto known = done.find(keyOf(v.p));
        if (known != done.end())
        {
            std::copy(first[known->second].p, first[known->second].p + 3, v.p);
            continue;
        }
        const Key own = keyOf(v.p);
        std::int64_t c[3];
        for (int i = 0; i < 3; i++)
            c[i] = static_cast<std::int64_t>(std::floor(static_cast<double>(v.p[i] - s.v[0].p[i]) / (e * 2)));
        std::size_t found = first.size();
        for (int k = 0; k < 27 && found == first.size(); k++)
        {
            const Key cell{{static_cast<std::uint32_t>(c[0] + k % 3 - 1), static_cast<std::uint32_t>(c[1] + k / 3 % 3 - 1), static_cast<std::uint32_t>(c[2] + k / 9 - 1)}};
            const auto it = cells.find(cell);
            if (it == cells.end())
                continue;
            for (const std::size_t f : it->second)
                if (length(at(first[f]) - at(v)) <= e)
                {
                    found = f;
                    break;
                }
        }
        if (found == first.size())
        {
            for (float& p : v.p)
                p += 0.0F;
            first.push_back(v);
            cells[Key{{static_cast<std::uint32_t>(c[0]), static_cast<std::uint32_t>(c[1]), static_cast<std::uint32_t>(c[2])}}].push_back(found);
        }
        done[own] = found;
        std::copy(first[found].p, first[found].p + 3, v.p);
    }
    Solid o;
    for (std::size_t t = 0; t < s.tag.size(); t++)
        addTriangle(o, s.v[t * 3], s.v[t * 3 + 1], s.v[t * 3 + 2], s.tag[t]);
    o.flipped = s.flipped;
    double volume = 0;
    const Vec zero = o.v.empty() ? Vec{} : at(o.v[0]);
    for (std::size_t t = 0; t < o.tag.size(); t++)
        volume += dot(at(o.v[t * 3]) - zero, cross(at(o.v[t * 3 + 1]) - zero, at(o.v[t * 3 + 2]) - zero));
    if (volume < 0)
    {
        o.flipped = !o.flipped;
        for (std::size_t t = 0; t < o.tag.size(); t++)
            std::swap(o.v[t * 3 + 1], o.v[t * 3 + 2]);
    }
    s = std::move(o);
}

List<Solid> separate(const Solid& s)
{
    Table<Key> ids(s.v.size() / 4);
    List<std::size_t> up;
    const auto root = [&](std::size_t a) {
        while (up[a] != a)
            a = up[a] = up[up[a]];
        return a;
    };
    List<std::size_t> own(s.tag.size());
    for (std::size_t t = 0; t < s.tag.size(); t++)
        for (std::size_t i = 0; i < 3; i++)
        {
            const auto r = ids.add(keyOf(s.v[t * 3 + i].p), static_cast<int>(up.size()));
            const auto at_ = static_cast<std::size_t>(*r.first);
            if (r.second)
                up.push_back(up.size());
            if (i == 0)
                own[t] = at_;
            else
                up[root(at_)] = root(own[t]);
        }
    Map<std::size_t, std::size_t> parts;
    List<Solid> out;
    for (std::size_t t = 0; t < s.tag.size(); t++)
    {
        const auto r = parts.emplace(root(own[t]), out.size());
        if (r.second)
        {
            out.emplace_back();
            out.back().flipped = s.flipped;
        }
        Solid& o = out[r.first->second];
        o.v.insert(o.v.end(), &s.v[t * 3], &s.v[t * 3] + 3);
        o.tag.push_back(s.tag[t]);
    }
    // a hollow belongs to the part around it: its own volume is negative
    List<Solid> whole;
    List<Solid> hollow;
    for (Solid& o : out)
        (measure(o).volume < 0 ? hollow : whole).push_back(std::move(o));
    for (Solid& h : hollow)
    {
        std::size_t best = whole.size();
        double small = 0;
        for (std::size_t i = 0; i < whole.size(); i++)
        {
            const double v = measure(whole[i]).volume;
            if (contains(whole[i], at(h.v[0])) && (best == whole.size() || v < small))
            {
                best = i;
                small = v;
            }
        }
        if (best == whole.size())
            continue;
        whole[best].v.insert(whole[best].v.end(), h.v.begin(), h.v.end());
        whole[best].tag.insert(whole[best].tag.end(), h.tag.begin(), h.tag.end());
    }
    return whole;
}

namespace
{

Solid cellOf(const Solid& s, const List<Vec>& points, std::size_t i, const Inside& look)
{
    List<std::pair<double, std::size_t>> order;
    for (std::size_t j = 0; j < points.size(); j++)
    {
        const double d = length(points[j] - points[i]);
        if (j != i && d > 0)
            order.emplace_back(d, j);
    }
    std::sort(order.begin(), order.end());
    Solid now = s, other;
    now.near.clear();
    for (int& t : now.tag)
        t = t == kOutside ? kOutside : kInside;
    const auto reach = [&] {
        double r = 0;
        for (const Vertex& v : now.v)
            r = std::max(r, length(at(v) - points[i]));
        return r;
    };
    double far = reach();
    for (const auto& [distance, j] : order)
    {
        if (distance / 2 > far || now.tag.empty())
            break;
        // both cells compute the same plane, bit by bit
        const std::size_t a = std::min(i, j), b = std::max(i, j);
        Plane p;
        p.n = unit(points[a] - points[b]);
        p.d = dot(p.n, (points[a] + points[b]) * 0.5);
        if (i == b)
            p = {p.n * -1.0, -p.d};
        const bool touched = std::any_of(now.v.begin(), now.v.end(), [&p](const Vertex& v) { return dot(p.n, at(v)) - p.d <= 0; });
        if (!touched)
            continue;
        cut(now, p, i == a, look, static_cast<int>(j), other);
        std::swap(now, other);
        far = reach();
    }
    tidy(now, look);
    return now;
}

// Is p, a point of the plane, in this triangle?
bool over(const Vertex* t, const Vec& p)
{
    const Vec a = at(t[0]), b = at(t[1]), c = at(t[2]), n = cross(b - a, c - a);
    return dot(cross(b - a, p - a), n) >= 0 && dot(cross(c - b, p - b), n) >= 0 && dot(cross(a - c, p - c), n) >= 0;
}

} // namespace

List<Solid> shatter(const Solid& s, const List<Vec>& points, const Inside& look, bool split, const std::atomic<bool>* stop)
{
    const std::size_t n = points.size();
    List<List<Solid>> cells(n);
    const auto cell = [&](std::size_t i) {
        Solid c = cellOf(s, points, i, look);
        if (split && !c.tag.empty())
            cells[i] = separate(c);
        else if (!c.tag.empty())
            cells[i].push_back(std::move(c));
    };
#if defined(__EMSCRIPTEN__)
    for (std::size_t i = 0; i < n && !(stop && *stop); i++)
        cell(i);
#else
    std::atomic<std::size_t> next{0};
    std::atomic<bool> failed{false};
    const auto work = [&] {
        try
        {
            for (std::size_t i = next++; i < n && !failed && !(stop && *stop); i = next++)
                cell(i);
        }
        catch (const std::exception&)
        {
            failed = true;
        }
    };
    List<std::thread> threads;
    const std::size_t most = std::min<std::size_t>({n / 4, std::max(1U, std::thread::hardware_concurrency()), 8});
    for (std::size_t i = 1; i < most; i++)
    {
        try
        {
            threads.emplace_back(work);
        }
        catch (const std::exception&) // no more threads: the others do it
        {
            break;
        }
    }
    work();
    for (std::thread& t : threads)
        t.join();
    if (failed)
        throw std::bad_alloc();
#endif
    if (stop && *stop)
        return {};
    List<int> first(n + 1, 0);
    for (std::size_t i = 0; i < n; i++)
        first[i + 1] = first[i] + static_cast<int>(cells[i].size());
    // the area between the pieces: every triangle of a cut belongs to the part of the other cell that is behind its middle
    Map<std::pair<int, int>, double> area;
    for (std::size_t i = 0; i < n; i++)
        for (std::size_t k = 0; k < cells[i].size(); k++)
        {
            const Solid& c = cells[i][k];
            for (std::size_t t = 0; t < c.tag.size(); t++)
            {
                if (c.tag[t] < 0)
                    continue;
                const auto j = static_cast<std::size_t>(c.tag[t]);
                const Vec a = at(c.v[t * 3]), b = at(c.v[t * 3 + 1]), d = at(c.v[t * 3 + 2]), middle = (a + b + d) * (1.0 / 3);
                std::size_t part = cells[j].size() == 1 ? 0 : cells[j].size();
                for (std::size_t q = 0; q < cells[j].size() && part == cells[j].size(); q++)
                    for (std::size_t u = 0; u < cells[j][q].tag.size(); u++)
                        if (cells[j][q].tag[u] == static_cast<int>(i) && over(&cells[j][q].v[u * 3], middle))
                        {
                            part = q;
                            break;
                        }
                if (part < cells[j].size())
                {
                    const int x = first[i] + static_cast<int>(k), y = first[j] + static_cast<int>(part);
                    area[{std::min(x, y), std::max(x, y)}] += length(cross(b - a, d - a)) / 4; // both sides add half
                }
            }
        }
    List<Solid> out;
    for (auto& c : cells)
        for (Solid& part : c)
        {
            for (int& t : part.tag)
                t = t == kOutside ? kOutside : kInside;
            out.push_back(std::move(part));
        }
    for (const auto& [pair, a] : area)
    {
        out[static_cast<std::size_t>(pair.first)].near.emplace_back(pair.second, static_cast<float>(a));
        out[static_cast<std::size_t>(pair.second)].near.emplace_back(pair.first, static_cast<float>(a));
    }
    return out;
}

bool contains(const Solid& s, const Vec& p)
{
    // how much of the view around p the triangles take: also right for solids that are not quite closed
    double sum = 0;
    for (std::size_t t = 0; t < s.tag.size(); t++)
    {
        const Vec a = at(s.v[t * 3]) - p, b = at(s.v[t * 3 + 1]) - p, c = at(s.v[t * 3 + 2]) - p;
        const double x = length(a), y = length(b), z = length(c);
        sum += std::atan2(dot(a, cross(b, c)), x * y * z + dot(a, b) * z + dot(b, c) * x + dot(c, a) * y);
    }
    return sum > 3.14159265358979; // half of the 2 pi of a point inside
}

List<Vec> makePoints(const Solid& s, const PatternDef& def)
{
    Random random(def.seed);
    const Measure m = measure(s);
    const Vec size = m.high - m.low;
    List<Vec> out;
    const auto some = static_cast<std::size_t>(def.count);
    const auto even = [&](std::size_t n) {
        for (std::size_t tries = 0; out.size() < n && tries < n * 40; tries++)
        {
            const Vec p{random.between(m.low.x, m.high.x), random.between(m.low.y, m.high.y), random.between(m.low.z, m.high.z)};
            if (contains(s, p))
                out.push_back(p);
        }
    };
    if (def.pattern == Impact)
    {
        // most of them near the point, a quarter everywhere
        for (std::size_t tries = 0; out.size() < some - some / 4 && tries < some * 60; tries++)
        {
            const Vec way = unit({random.between(-1, 1), random.between(-1, 1), random.between(-1, 1)});
            const Vec p = def.at + way * (def.radius * std::pow(random.next(), 1.5));
            if (tries > some * 30 || contains(s, p))
                out.push_back(p);
        }
        even(some);
    }
    else if (def.pattern == Glass)
    {
        const Vec n = unit(def.way), u = unit(std::fabs(n.x) < 0.7 ? cross(n, {1, 0, 0}) : cross(n, {0, 1, 0})), v = cross(n, u);
        const double most = length(size);
        const int rays = std::max(5, static_cast<int>(std::sqrt(static_cast<double>(some) * 1.8)));
        out.push_back(def.at);
        double r = def.radius * 0.35;
        for (int ring = 0; out.size() < some && ring < 60; ring++)
        {
            const double shift = random.next() * 6.2831853;
            for (int k = 0; k < rays && out.size() < some; k++)
            {
                const double a = shift + 6.2831853 * (k + random.between(-0.3, 0.3)) / rays, q = r * random.between(0.85, 1.15);
                out.push_back(def.at + u * (std::cos(a) * q) + v * (std::sin(a) * q));
            }
            r = std::min(r * 1.75, most);
        }
    }
    else if (def.pattern == Bricks)
    {
        // rows of bricks twice as long as high, every second row shifted
        const double long_ = std::max(size.x, size.y), deep = std::min(size.x, size.y);
        double h = std::sqrt(long_ * size.z / (2.0 * static_cast<double>(some)));
        const int rows = std::max(1, static_cast<int>(std::lround(size.z / h)));
        h = size.z / rows;
        const int across = std::max(1, static_cast<int>(std::lround(long_ / (h * 2)))), layers = std::max(1, static_cast<int>(std::lround(deep / (h * 2))));
        const double w = long_ / across, q = deep / layers;
        for (int z = 0; z < rows; z++)
            for (int y = 0; y < layers; y++)
                for (int x = 0; x <= across; x++)
                {
                    const double a = (x + (z % 2 ? 0.0 : 0.5)) * w, b = (y + 0.5) * q;
                    if (z % 2 == 0 && x == across)
                        continue;
                    const double j = h * 0.04;
                    const Vec p{(size.x >= size.y ? a : b) + random.between(-j, j), (size.x >= size.y ? b : a) + random.between(-j, j), (z + 0.5) * h + random.between(-j, j)};
                    out.push_back(m.low + p);
                }
    }
    else
        even(some);
    if (out.empty())
        out.push_back(m.centre);
    return out;
}

List<Vec> hullPoints(const Solid& s, int most)
{
    List<Vec> out;
    Table<Key> taken;
    if (s.v.empty())
        return out;
    const auto add = [&](const Vec& way) {
        std::size_t best = 0;
        double far = -std::numeric_limits<double>::max();
        for (std::size_t i = 0; i < s.v.size(); i++)
        {
            const double d = dot(at(s.v[i]), way);
            if (d > far)
            {
                far = d;
                best = i;
            }
        }
        if (static_cast<int>(out.size()) < most && taken.add(keyOf(s.v[best].p), 0).second)
            out.push_back(at(s.v[best]));
    };
    // the corners of cuts are where they lean towards: along the axes and slanted ones first, then evenly around
    for (int i = 0; i < 27; i++)
        if (i != 13)
            add({i % 3 - 1.0 + 0.001 * i, i / 3 % 3 - 1.0 + 0.0013 * i, i / 9 - 1.0 + 0.0007 * i});
    const int n = most * 3;
    for (int i = 0; i < n && static_cast<int>(out.size()) < most; i++)
    {
        const double z = 1 - (2.0 * i + 1) / n, r = std::sqrt(1 - z * z), a = 2.39996323 * i;
        add({r * std::cos(a), r * std::sin(a), z});
    }
    return out;
}

bool transform(Solid& s, const double* m)
{
    const Vec a{m[0], m[1], m[2]}, b{m[4], m[5], m[6]}, c{m[8], m[9], m[10]};
    const double det = dot(a, cross(b, c));
    if (!std::isfinite(det) || det == 0 || !std::isfinite(m[12] + m[13] + m[14]))
        return false;
    const Vec na = cross(b, c) * (det < 0 ? -1.0 : 1.0), nb = cross(c, a) * (det < 0 ? -1.0 : 1.0), nc = cross(a, b) * (det < 0 ? -1.0 : 1.0);
    for (Vertex& v : s.v)
    {
        const Vec p = a * static_cast<double>(v.p[0]) + b * static_cast<double>(v.p[1]) + c * static_cast<double>(v.p[2]) + Vec{m[12], m[13], m[14]};
        const Vec n = unit(na * static_cast<double>(v.n[0]) + nb * static_cast<double>(v.n[1]) + nc * static_cast<double>(v.n[2]));
        v.p[0] = static_cast<float>(p.x) + 0.0F;
        v.p[1] = static_cast<float>(p.y) + 0.0F;
        v.p[2] = static_cast<float>(p.z) + 0.0F;
        v.n[0] = static_cast<float>(n.x);
        v.n[1] = static_cast<float>(n.y);
        v.n[2] = static_cast<float>(n.z);
    }
    if (det < 0)
    {
        s.flipped = !s.flipped;
        for (std::size_t t = 0; t < s.tag.size(); t++)
            std::swap(s.v[t * 3 + 1], s.v[t * 3 + 2]);
    }
    for (auto& n : s.near)
        n.second = static_cast<float>(static_cast<double>(n.second) * std::pow(std::fabs(det), 2.0 / 3.0));
    return true;
}

} // namespace gmfracture
