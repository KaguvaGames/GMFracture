// Pieces that were broken in advance, as bytes. "GFR1", how many, and for each: triangles, neighbours, flipped, then the sides (1 byte for each
// triangle), the corners (36 bytes each) and the neighbours (8 bytes each). Little-endian, as every platform of GameMaker
#include "solid.h"

#include <cmath>
#include <cstring>

namespace gmfracture
{

static_assert(sizeof(Vertex) == 36, "a corner has 36 bytes");

List<unsigned char> writeSolids(const List<const Solid*>& list)
{
    List<unsigned char> o{'G', 'F', 'R', '1'};
    const auto put = [&o](const void* p, std::size_t n) {
        const auto* b = static_cast<const unsigned char*>(p);
        o.insert(o.end(), b, b + n);
    };
    const auto put32 = [&put](std::uint32_t v) { put(&v, 4); };
    put32(static_cast<std::uint32_t>(list.size()));
    for (const Solid* s : list)
    {
        put32(static_cast<std::uint32_t>(s->tag.size()));
        put32(static_cast<std::uint32_t>(s->near.size()));
        put32(s->flipped ? 1U : 0U);
        for (const int t : s->tag)
            o.push_back(t == kOutside ? 0 : 1);
        if (!s->v.empty())
            put(s->v.data(), s->v.size() * sizeof(Vertex));
        for (const auto& [other, area] : s->near)
        {
            put(&other, 4);
            put(&area, 4);
        }
    }
    return o;
}

bool readSolids(const unsigned char* p, std::size_t n, List<Solid>& out)
{
    std::size_t at = 4;
    const auto get32 = [&](std::uint32_t& v) {
        if (n - at < 4)
            return false;
        std::memcpy(&v, p + at, 4);
        at += 4;
        return true;
    };
    std::uint32_t count = 0;
    if (n < 8 || std::memcmp(p, "GFR1", 4) != 0 || !get32(count) || count > n / 12)
        return false;
    for (std::uint32_t i = 0; i < count; i++)
    {
        std::uint32_t triangles = 0, near = 0, flipped = 0;
        if (!get32(triangles) || !get32(near) || !get32(flipped) || flipped > 1)
            return false;
        if (static_cast<std::uint64_t>(triangles) * 109 + static_cast<std::uint64_t>(near) * 8 > n - at)
            return false;
        Solid s;
        s.flipped = flipped != 0;
        for (std::uint32_t t = 0; t < triangles; t++)
            s.tag.push_back(p[at++] ? kInside : kOutside);
        s.v.resize(static_cast<std::size_t>(triangles) * 3);
        if (triangles)
            std::memcpy(static_cast<void*>(s.v.data()), p + at, s.v.size() * sizeof(Vertex));
        at += s.v.size() * sizeof(Vertex);
        for (const Vertex& v : s.v)
            for (int k = 0; k < 3; k++)
                if (!std::isfinite(v.p[k]) || !std::isfinite(v.n[k]) || !std::isfinite(v.uv[k % 2]))
                    return false;
        for (std::uint32_t k = 0; k < near; k++)
        {
            std::pair<int, float> o;
            std::memcpy(&o.first, p + at, 4);
            std::memcpy(&o.second, p + at + 4, 4);
            at += 8;
            if (o.first < 0 || o.first >= static_cast<int>(count) || !std::isfinite(o.second))
                return false;
            s.near.push_back(o);
        }
        out.push_back(std::move(s));
    }
    return at == n;
}

} // namespace gmfracture
