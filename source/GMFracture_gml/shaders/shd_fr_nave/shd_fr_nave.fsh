// The inside of a dark church. The sun comes through the coloured window (u_map3: its glass as the sun sees it), also in the air
precision highp float;

uniform vec3 u_sun;
uniform vec3 u_suncolor;
uniform vec3 u_eye;
uniform vec4 u_mood;        // -, time, how much of the glass is still there, dust in the air
uniform float u_texel;
uniform vec4 u_way[4];      // the world -> place in u_map and u_map3
uniform sampler2D u_map;
uniform sampler2D u_map3;

varying vec3 v_normal;
varying vec3 v_place;
varying vec3 v_world;
varying vec3 v_light;
varying vec4 v_kind;

float fade(float a, float b, float x) { return 1.0 - smoothstep(b, a, x); } // 1 before b, 0 after a
float depth_of(vec4 c) { return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float hash(vec3 p)
{
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
uniform sampler2D u_noise;   // 256 x 256 chance numbers, the second colour is the first one moved by (37, 17)
float noise(vec3 p)
{
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    vec2 c = texture2D(u_noise, (i.xy + vec2(37.0, 17.0) * i.z + f.xy + 0.5) / 256.0).rg;
    return mix(c.x, c.y, f.z);
}
float cloud(vec3 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.17; }
vec3 film(vec3 c)
{
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    return pow(c, vec3(1.0 / 2.2));
}
vec3 way(vec3 w) { return (w.x * u_way[0] + w.y * u_way[1] + w.z * u_way[2] + u_way[3]).xyz; }
vec3 outside(vec3 d)
{
    float sun = max(0.0, -dot(d, u_sun));
    return vec3(0.95, 1.10, 1.35) * (0.75 + 0.35 * cloud(d * 6.0)) + vec3(6.0, 4.6, 3.0) * pow(sun, 60.0);
}

void main()
{
    vec3 ray = normalize(v_world - u_eye), p = v_place, n = normalize(v_normal), base;
    float kind = v_kind.x, gloss = 0.1, far = length(v_world - u_eye);
    if (kind > 7.5 && kind < 8.5) // outside, seen through the window
    {
        gl_FragColor = vec4(film(outside(ray)), 0.6);
        return;
    }
    vec3 flat_n = n;
    if (kind < 40.5) // walls, columns, ceiling
    {
        vec3 w = v_world;
        float row = floor(w.z / 0.9), along = abs(flat_n.x) > 0.7 ? w.y : (abs(flat_n.y) > 0.7 ? w.x : w.y), col = along / 1.5 + 0.5 * mod(row, 2.0);
        float gap = min((0.5 - abs(fract(col) - 0.5)) * 1.5, (0.5 - abs(fract(w.z / 0.9) - 0.5)) * 0.9);
        base = vec3(0.44, 0.39, 0.33) * (0.72 + 0.28 * hash(vec3(floor(col), row, 3.0))) * (0.75 + 0.4 * cloud(w * 1.5)) * (0.9 + 0.2 * noise(w * 15.0));
        base *= mix(0.55, 1.0, smoothstep(0.006, 0.028, gap));
        n = normalize(n + (vec3(noise(w * 8.0), noise(w * 8.0 + 5.0), noise(w * 8.0 + 11.0)) - 0.5) * 0.22);
    }
    else if (kind < 41.5) // the floor: polished slabs, and a red carpet in the middle
    {
        vec2 s = p.xy / 1.6, id = floor(s);
        float dark = mod(id.x + id.y, 2.0), gap = min(0.5 - abs(fract(s.x) - 0.5), 0.5 - abs(fract(s.y) - 0.5)) * 1.6, vein = 1.0 - abs(sin(p.x * 1.2 + p.y * 0.8 + 6.0 * cloud(p * 0.8 + dark * 9.0)));
        base = mix(vec3(0.46, 0.42, 0.36), vec3(0.075, 0.070, 0.075), dark) * (0.8 + 0.3 * hash(vec3(id, 1.0))) + vec3(0.10) * pow(vein, 14.0);
        base *= mix(0.4, 1.0, smoothstep(0.008, 0.022, gap));
        gloss = 1.0;
        float side = abs(p.x);
        if (side < 1.5)
        {
            base = mix(vec3(0.34, 0.020, 0.028), vec3(0.62, 0.38, 0.08), fade(0.03, 0.02, abs(side - 1.32)) + fade(0.02, 0.01, abs(side - 1.20))) * (0.6 + 0.6 * noise(p * vec3(30.0, 60.0, 1.0)));
            gloss = 0.03;
        }
        else n = normalize(n + (vec3(noise(p * 2.3), noise(p * 2.3 + 5.0), 0.5) - 0.5) * 0.012);
    }
    else if (kind < 42.5) // benches
    {
        base = mix(vec3(0.085, 0.036, 0.016), vec3(0.21, 0.095, 0.042), cloud(v_world * vec3(1.2, 9.0, 9.0)));
        gloss = 0.25;
    }
    else if (kind < 43.5)
    {
        base = vec3(0.10, 0.10, 0.11);
        gloss = 1.5;
    }
    else // candles
    {
        float flame = step(0.94, v_kind.y + v_kind.z * 0.0);
        gl_FragColor = vec4(mix(vec3(0.95, 0.80, 0.60), vec3(1.0, 0.78, 0.42), smoothstep(0.0, 0.2, p.z)), smoothstep(0.02, 0.10, p.z));
        return;
    }
    // the sun, through the glass
    float diffuse = max(0.0, -dot(n, u_sun));
    vec3 sun = vec3(0.0);
    vec2 at = v_light.xy / u_texel - 0.5, part = fract(at), start = (floor(at) - 0.5) * u_texel;
    float depth = v_light.z - (0.0009 + 0.0020 * (1.0 - max(0.0, -dot(flat_n, u_sun)))), shade = 0.0;
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
    {
        float w = (x == 0 ? 1.0 - part.x : x == 3 ? part.x : 1.0) * (y == 0 ? 1.0 - part.y : y == 3 ? part.y : 1.0);
        shade += w * step(depth, depth_of(texture2D(u_map, start + vec2(float(x), float(y)) * u_texel)));
    }
    shade /= 9.0;
    for (int i = 0; i < 4; i++) sun += 0.25 * texture2D(u_map3, v_light.xy + (vec2(mod(float(i), 2.0), floor(float(i) * 0.5)) - 0.5) * 3.0 * u_texel).rgb;
    if (any(greaterThan(abs(v_light.xy - 0.5), vec2(0.495)))) shade = 0.0;
    // the window as a large soft lamp
    vec3 to = vec3(0.0, 11.5, 8.0) - v_world;
    float away = length(to), soft = max(0.0, dot(n, to / away) * 0.75 + 0.25) * max(0.05, to.y / away) / (1.0 + away * away * 0.012);
    vec3 glass = mix(vec3(1.25, 1.20, 1.15), vec3(0.34, 0.24, 0.62), u_mood.z);
    vec3 light = vec3(0.016, 0.019, 0.032) * (1.3 + 0.5 * n.z) + glass * soft * 0.55;
    // candles on both sides
    for (int k = 0; k < 4; k++)
    {
        vec3 c = vec3(mod(float(k), 2.0) < 0.5 ? -5.0 : 5.0, k < 2 ? 7.5 : -2.5, 2.3) - v_world;
        float l = length(c);
        light += vec3(1.0, 0.46, 0.13) * 1.5 * max(0.0, dot(n, c / l) * 0.7 + 0.3) / (0.4 + l * l) * (0.92 + 0.08 * sin(u_mood.y * 11.0 + float(k) * 2.0));
    }
    vec3 color = base * (light + u_suncolor * diffuse * shade * sun);
    vec3 h = normalize(-ray - u_sun), back = reflect(ray, n);
    color += gloss * 0.05 * u_suncolor * sun * shade * pow(max(0.0, dot(n, h)), 90.0) * 8.0;
    if (gloss > 0.5) // the window again, in the floor
    {
        float fresnel = 0.05 + 0.95 * pow(1.0 - max(0.0, dot(n, -ray)), 4.0), t = (12.0 - v_world.y) / max(0.02, back.y);
        vec3 q = v_world + back * t, seen = vec3(0.012, 0.012, 0.018) + glass * 0.02;
        if (back.y > 0.02 && length(q.xz - vec2(0.0, 8.0)) < 4.6) seen = outside(back) * texture2D(u_map3, way(q).xy).rgb;
        color += min(gloss, 1.0) * fresnel * seen;
    }
    // light in the dusty air between here and the eye
    vec3 air = vec3(0.0);
    float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))), long_ = min(far, 40.0);
    for (int i = 0; i < 26; i++)
    {
        float t = (float(i) + turn) / 26.0 * long_;
        vec3 w = u_eye + ray * t, l = way(w);
        float in_ = step(abs(l.x - 0.5), 0.49) * step(abs(l.y - 0.5), 0.49) * step(w.y, 11.8);
        air += in_ * step(l.z, depth_of(texture2D(u_map, l.xy))) * texture2D(u_map3, l.xy).rgb;
    }
    air *= long_ / 26.0;
    float puffs = 0.65 + 0.7 * noise(v_world * 0.35 + vec3(0.0, u_mood.y * 0.1, u_mood.y * -0.08));
    color = color * exp(-far * 0.006) + air * u_suncolor * u_mood.w * puffs * (0.35 + 1.3 * pow(max(0.0, dot(ray, -u_sun)), 3.0));
    gl_FragColor = vec4(film(color), 0.0);
}
