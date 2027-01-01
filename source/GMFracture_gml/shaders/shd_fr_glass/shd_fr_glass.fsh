// A round window of coloured glass, painted with numbers. u_mode 0: what it lets through (multiplied), 1: what shines on it (added), 2: the same as 0 as light
precision highp float;

uniform vec3 u_sun;
uniform vec3 u_suncolor;
uniform vec3 u_eye;
uniform float u_mode;
uniform float u_texel;
uniform sampler2D u_map;

varying vec3 v_normal;
varying vec3 v_place;
varying vec3 v_world;
varying vec3 v_light;
varying vec4 v_kind;

float depth_of(vec4 c) { return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// light through the place q (radius 1). a: 0 where the lead is
vec4 window(vec2 q)
{
    float r = length(q), a = atan(q.x, q.y) / 6.2831853, lead = 9.0, k, x, d, id = 0.0;
    vec3 c;
    vec3 ruby = vec3(0.95, 0.035, 0.045), blue = vec3(0.025, 0.11, 0.95), sea = vec3(0.02, 0.55, 0.85), gold = vec3(1.0, 0.60, 0.05), green = vec3(0.03, 0.62, 0.16), purple = vec3(0.45, 0.05, 0.75), pale = vec3(1.0, 0.86, 0.55);
    if (r < 0.15)
    {
        k = a * 6.0;
        x = (fract(k) - 0.5) * 6.2831853 * r / 6.0;
        d = 0.055 + 0.040 * abs(cos(a * 6.2831853 * 3.0)) - r;
        c = d > 0.0 ? gold : ruby;
        lead = min(abs(d), 0.15 - r);
    }
    else if (r < 0.47)
    {
        k = a * 8.0;
        id = floor(k);
        x = (fract(k) - 0.5) * 6.2831853 * r / 8.0;
        d = 1.0 - length(vec2(x / (0.020 + 0.30 * (r - 0.10)), (r - 0.31) / 0.145));
        float in_ = 1.0 - length(vec2(x / (0.010 + 0.15 * (r - 0.10)), (r - 0.33) / 0.085));
        c = in_ > 0.0 ? gold : (d > 0.0 ? ruby : (r > 0.34 ? blue : sea));
        lead = min(min(abs(d) * 0.07, abs(in_) * 0.045), min(r - 0.15, 0.47 - r));
        if (d < 0.0) lead = min(lead, abs(abs(x) - 3.14159265 * r / 8.0));
    }
    else if (r < 0.83)
    {
        k = a * 16.0;
        id = floor(k);
        float even = mod(id, 2.0);
        x = (fract(k) - 0.5) * 6.2831853 * r / 16.0;
        float ball = length(vec2(x, r - 0.735)) - 0.062, inner = length(vec2(x, r - 0.735)) - 0.030;
        d = 1.0 - length(vec2(x / (0.085 * smoothstep(0.44, 0.70, r)), (r - 0.58) / 0.105));
        c = ball < 0.0 ? (inner < 0.0 ? pale : (even > 0.5 ? gold : ruby)) : (d > 0.0 && r < 0.665 ? (even > 0.5 ? green : purple) : (even > 0.5 ? blue : sea));
        lead = min(min(abs(ball), abs(inner)), min(r - 0.47, 0.83 - r));
        if (ball > 0.0) lead = min(lead, d > 0.0 && r < 0.665 ? min(abs(d) * 0.05, abs(r - 0.665)) : min(abs(d) * 0.05, abs(abs(x) - 3.14159265 * r / 16.0)));
    }
    else
    {
        k = a * 32.0;
        id = floor(k);
        x = (fract(k) - 0.5) * 6.2831853 * r / 32.0;
        d = length(vec2(x, r - 0.91)) - 0.052;
        c = d < 0.0 ? (mod(id, 2.0) > 0.5 ? ruby : gold) : blue;
        lead = min(min(abs(d), abs(abs(x) - 3.14159265 * r / 32.0)), min(r - 0.83, 0.985 - r));
    }
    c *= 0.72 + 0.55 * noise(q * 21.0 + id * 3.0) * (0.7 + 0.6 * noise(q * 73.0)); // old glass: not even
    return vec4(c, smoothstep(0.0055, 0.0085, lead));
}

void main()
{
    vec4 w = window(v_place.xz / 4.6);
    vec3 tint = mix(w.rgb * w.a, vec3(0.45, 0.80, 0.72) * (0.35 + 0.65 * w.a), v_kind.y * step(0.5, abs(v_kind.y)) * 0.6);
    if (u_mode > 1.5)
    {
        gl_FragColor = vec4(tint, 1.0);
        return;
    }
    if (u_mode < 0.5)
    {
        gl_FragColor = vec4(pow(tint, vec3(1.0 / 1.35)) * 0.9, 1.0);
        return;
    }
    vec3 to_eye = normalize(u_eye - v_world), n = normalize(v_normal);
    if (dot(n, to_eye) < 0.0) n = -n;
    n = normalize(n + (vec3(noise(v_place.xz * 9.0), noise(v_place.xz * 9.0 + 7.0), noise(v_place.xz * 9.0 + 19.0)) - 0.5) * 0.10);
    float depth = v_light.z - 0.0015, lit = 0.0;
    for (int i = 0; i < 4; i++) lit += 0.25 * step(depth, depth_of(texture2D(u_map, v_light.xy + (vec2(mod(float(i), 2.0), floor(float(i) * 0.5)) - 0.5) * 2.0 * u_texel)));
    if (any(greaterThan(abs(v_light.xy - 0.5), vec2(0.495)))) lit = 0.0;
    float through = pow(max(0.0, dot(-to_eye, -u_sun)), 7.0), facing = dot(n, to_eye), back = abs(dot(n, u_sun));
    vec3 h = normalize(to_eye - u_sun), mirror = reflect(-to_eye, n);
    float glint = pow(abs(dot(n, h)), 130.0) * 9.0 * w.a + pow(abs(dot(n, h)), 18.0) * 0.18;
    vec3 c = tint * u_suncolor * lit * (0.008 + 0.014 * back + 0.022 * through) + u_suncolor * lit * glint * 0.15;
    c += (0.04 + 0.96 * pow(1.0 - facing, 5.0)) * vec3(0.30, 0.34, 0.45) * (0.4 + 0.6 * max(0.0, mirror.z));
    c += v_kind.y * step(0.5, v_kind.y) * vec3(0.5, 0.95, 0.85) * (0.10 + 0.9 * lit); // the broken edges
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    gl_FragColor = vec4(pow(c, vec3(1.0 / 2.2)), min(1.0, lit * glint * 0.4));
}
