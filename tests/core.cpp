// The C++ alone: bash tests/run.sh
#include "solid.h"
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <functional>
#include <random>
using namespace gmfracture;
static int passed = 0, failed = 0;
static void check(bool ok, const char* what, double a = 0, double b = 0) { ok ? passed++ : failed++; if (!ok && failed < 40) std::printf("FAILED %s   %.9g %.9g\n", what, a, b); }
static double now() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static void tri(Solid& s, Vec a, Vec b, Vec c) { for (const Vec& p : {a, b, c}) { Vertex v; v.p[0] = float(p.x); v.p[1] = float(p.y); v.p[2] = float(p.z); v.n[2] = 1; s.v.push_back(v); } s.tag.push_back(kOutside); }
// a turned shape: (radius, z) from the bottom to the top on the outside, and back inside
static Solid lathe(const std::vector<std::pair<double, double>>& l, int n)
{
    Solid s;
    const auto p = [&](std::size_t i, int k) { const double a = 6.283185307179586 * (k % n) / n; return Vec{l[i].first * std::cos(a), l[i].first * std::sin(a), l[i].second}; };
    for (std::size_t i = 0; i + 1 < l.size(); i++) for (int k = 0; k < n; k++) { if (l[i].first > 0) tri(s, p(i, k), p(i, k + 1), p(i + 1, k + 1)); if (l[i + 1].first > 0) tri(s, p(i, k), p(i + 1, k + 1), p(i + 1, k)); }
    prepare(s); return s;
}
static Solid box(double x, double y, double z)
{
    Solid s; const auto c = [&](int i) { return Vec{i & 1 ? x : -x, i & 2 ? y : -y, i & 4 ? z : -z}; };
    for (const auto& f : {std::array<int, 4>{0, 2, 3, 1}, {4, 5, 7, 6}, {0, 1, 5, 4}, {2, 6, 7, 3}, {0, 4, 6, 2}, {1, 3, 7, 5}}) { tri(s, c(f[0]), c(f[1]), c(f[2])); tri(s, c(f[0]), c(f[2]), c(f[3])); }
    prepare(s); return s;
}
static Solid ball(int n) { std::vector<std::pair<double, double>> l; for (int i = 0; i <= n; i++) { const double a = 3.141592653589793 * i / n; l.emplace_back(i == 0 || i == n ? 0 : std::sin(a), -std::cos(a)); } return lathe(l, n * 2); }
static Solid torus(int n)
{
    Solid s; const auto p = [&](int i, int k) { const double a = 6.283185307179586 * (i % n) / n, b = 6.283185307179586 * (k % n) / n, r = 1 + 0.4 * std::cos(b); return Vec{r * std::cos(a), r * std::sin(a), 0.4 * std::sin(b)}; };
    for (int i = 0; i < n; i++) for (int k = 0; k < n; k++) { tri(s, p(i, k), p(i + 1, k), p(i + 1, k + 1)); tri(s, p(i, k), p(i + 1, k + 1), p(i, k + 1)); }
    prepare(s); return s;
}
int main()
{
    std::mt19937 rng(5); const auto rnd = [&](double a, double b) { return a + (b - a) * double(rng() % 1000001) / 1e6; };
    Solid vase = lathe({{0, 0}, {0.5, 0}, {0.9, 0.6}, {1, 1.2}, {0.7, 2}, {0.4, 2.6}, {0.6, 3}, {0.52, 3}, {0.32, 2.6}, {0.62, 2}, {0.9, 1.2}, {0.8, 0.62}, {0.45, 0.1}, {0, 0.1}}, 48);
    Solid two = ball(12); { Solid b = ball(10); const double m[16] = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 3, 0, 0, 1}; transform(b, m); two.v.insert(two.v.end(), b.v.begin(), b.v.end()); two.tag.insert(two.tag.end(), b.tag.begin(), b.tag.end()); }
    Solid shell = ball(16); { Solid b = ball(12); const double m[16] = {0.7, 0, 0, 0, 0, 0.7, 0, 0, 0, 0, 0.7, 0, 0, 0, 0, 1}; transform(b, m); for (std::size_t t = 0; t < b.tag.size(); t++) std::swap(b.v[t * 3 + 1], b.v[t * 3 + 2]); shell.v.insert(shell.v.end(), b.v.begin(), b.v.end()); shell.tag.insert(shell.tag.end(), b.tag.begin(), b.tag.end()); }
    struct Named { const char* name; Solid s; };
    std::vector<Named> all; all.push_back({"box", box(1, 2, 0.5)}); all.push_back({"ball", ball(24)}); all.push_back({"vase", vase}); all.push_back({"torus", torus(32)}); all.push_back({"two", two}); all.push_back({"shell", shell});
    const Measure b0 = measure(all[0].s); check(std::fabs(b0.volume - 8) < 1e-6 && b0.closed && std::fabs(b0.area - 28) < 1e-6, "box", b0.volume, b0.area);
    { Solid f = box(1, 1, 1); for (std::size_t t = 0; t < f.tag.size(); t++) std::swap(f.v[t * 3 + 1], f.v[t * 3 + 2]); prepare(f); check(f.flipped && std::fabs(measure(f).volume - 8) < 1e-6, "inside out"); }
    check(contains(vase, {0.78, 0, 0.5}) && !contains(vase, {0, 0, 1.2}) && contains(vase, {0.95, 0, 1.2}), "contains");
    check(separate(two).size() == 2 && separate(shell).size() == 1 && std::fabs(measure(separate(shell)[0]).volume - measure(shell).volume) < 1e-6, "separate");
    const Inside look{0xFF0000FFU, 2};
    for (Named& a : all)
    {
        const Measure w = measure(a.s); check(w.closed, a.name);
        double worst = 0; int open = 0;
        for (int k = 0; k < 400; k++)
        {
            Plane p; const int kind = k % 8;
            p.n = kind < 3 ? Vec{kind == 0 ? 1.0 : 0, kind == 1 ? 1.0 : 0, kind == 2 ? 1.0 : 0} : Vec{rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)}; // along the axes: through corners and along faces
            const double l = std::sqrt(p.n.x * p.n.x + p.n.y * p.n.y + p.n.z * p.n.z); if (l < 0.01) continue; p.n = {p.n.x / l, p.n.y / l, p.n.z / l};
            const std::size_t c = rng() % a.s.v.size(); p.d = k % 3 == 0 ? p.n.x * a.s.v[c].p[0] + p.n.y * a.s.v[c].p[1] + p.n.z * a.s.v[c].p[2] : rnd(-1.5, 1.5); if (kind < 3 && k % 2) p.d = std::round(p.d * 2) / 2;
            Solid x, y; cut(a.s, p, true, look, kInside, x); cut(a.s, {{-p.n.x, -p.n.y, -p.n.z}, -p.d}, false, look, kInside, y);
            const Measure mx = measure(x), my = measure(y); const double e = std::fabs(mx.volume + my.volume - w.volume) / w.volume; worst = std::max(worst, e);
            open += (!x.tag.empty() && !mx.closed) + (!y.tag.empty() && !my.closed);
            check(e < 1e-5, "volume of the halves", e, k); check(std::fabs(mx.areaInside - my.areaInside) < 1e-4, "the same cut on both sides", mx.areaInside, my.areaInside);
        }
        std::printf("%-6s %5zu triangles: 400 cuts, worst volume error %.2g, not closed %d\n", a.name, a.s.triangles(), worst, open); check(open == 0, "closed after a cut", open);
        for (int pattern = 0; pattern < 4; pattern++) for (int count : {2, 12, 60, 200})
        {
            PatternDef d; d.pattern = pattern; d.count = count; d.seed = std::uint32_t(count + pattern); d.at = {0.8, 0, 0.8}; d.way = {1, 0, 0}; d.radius = 0.5;
            const auto pts = makePoints(a.s, d); double t = now(); const auto pieces = shatter(a.s, pts, look, true); t = now() - t;
            double v = 0; int bad = 0; std::size_t n = 0; double inside = 0; double border = 0; bool pairs = true;
            for (std::size_t i = 0; i < pieces.size(); i++) { const Measure m = measure(pieces[i]); v += m.volume; bad += !m.closed; n += pieces[i].triangles(); inside += m.areaInside;
                for (const auto& o : pieces[i].near) { border += double(o.second); bool back = false; for (const auto& q : pieces[std::size_t(o.first)].near) back |= q.first == int(i) && std::fabs(q.second - o.second) < 1e-3F + 0.01F * o.second; if (!back && o.second >= 1e-3F) { pairs = false; float b = -1; for (const auto& q : pieces[std::size_t(o.first)].near) if (q.first == int(i)) b = q.second; std::printf("   border %zu-%d: %g and %g\n", i, o.first, double(o.second), double(b)); } } }
            check(std::fabs(v / w.volume - 1) < 2e-5, "volume of the pieces", v, w.volume); check(bad == 0, "closed pieces", bad, double(pieces.size())); check(std::fabs(inside - border) < 1e-3 * (1 + inside), "borders", inside, border); check(pairs, "neighbours know each other", count, pattern);
            if (count == 60) std::printf("   pattern %d: %3zu pieces of %zu points, %6zu triangles, %6.1f ms, volume %.7f, open %d\n", pattern, pieces.size(), pts.size(), n, t, v / w.volume, bad);
        }
        {   // through a file
            PatternDef d; d.count = 9; const auto p = shatter(a.s, makePoints(a.s, d), look, true); List<const Solid*> l; for (const auto& q : p) l.push_back(&q); auto f = writeSolids(l); List<Solid> r;
            check(readSolids(f.data(), f.size(), r) && r.size() == p.size() && measure(r[0]).volume == measure(p[0]).volume && r[0].near == p[0].near, "file");
            for (int k = 0; k < 400; k++) { auto g = f; if (k % 2) g.resize(rng() % g.size()); else g[rng() % (k % 4 ? g.size() : 60)] = static_cast<unsigned char>(rng()); List<Solid> q; readSolids(g.data(), g.size(), q); } }
        const auto h = hullPoints(a.s, 32); check(h.size() >= 8 && h.size() <= 32, "hull points", double(h.size()));
    }
    {   // pieces of pieces of pieces
        List<Solid> now_{all[2].s}; const double whole = measure(all[2].s).volume; for (int round = 0; round < 3; round++) { List<Solid> next; for (const Solid& s : now_) { PatternDef d; d.count = 5; d.seed = std::uint32_t(next.size() + 1); for (Solid& q : shatter(s, makePoints(s, d), look, true)) next.push_back(std::move(q)); } now_ = std::move(next); }
        double v = 0; int bad = 0; for (const Solid& s : now_) { const Measure m = measure(s); v += m.volume; bad += !m.closed; } std::printf("three times: %zu pieces, volume %.7f, open %d\n", now_.size(), v / whole, bad); check(std::fabs(v / whole - 1) < 5e-5 && bad == 0, "three times", v, bad); }
    {   // rubbish: any answer, no crash
        for (int k = 0; k < 3000; k++) { Solid s; const int n = 1 + int(rng() % 30); for (int i = 0; i < n; i++) { const auto r = [&] { return Vec{std::round(rnd(-2, 2)), std::round(rnd(-2, 2)), std::round(rnd(-2, 2))}; }; tri(s, r(), r(), r()); } prepare(s); PatternDef d; d.pattern = k % 4; d.count = 1 + k % 20; d.seed = std::uint32_t(k); if (!s.tag.empty()) { const auto p = shatter(s, makePoints(s, d), look, true); separate(s); for (const auto& q : p) hullPoints(q, 20); } } check(true, "rubbish"); }
    std::printf("%d passed, %d failed\n", passed, failed); return failed != 0;
}
