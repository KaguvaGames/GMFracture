// Marble, clay and fruit made of numbers: the colour depends on the place in the whole model, so that it goes on inside a piece
precision highp float;

uniform vec3 u_sun;         // where the light goes
uniform vec3 u_eye;
uniform float u_texel;      // size of a pixel of the shadow map
uniform vec4 u_above[4];    // the world -> place in the map from above and depth
uniform sampler2D u_map;
uniform sampler2D u_map2;

varying vec3 v_normal;
varying vec3 v_turned;
varying vec3 v_place;
varying vec3 v_world;
varying vec3 v_light;
varying vec4 v_kind;

float depth_of(vec4 c) { return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float hash(vec3 p)
{
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 p)
{
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float cloud(vec3 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.17; }
vec3 sky(vec3 d) // a late afternoon
{
    float up = max(0.0, d.z), sun = max(0.0, -dot(d, u_sun));
    vec3 c = mix(vec3(0.80, 0.50, 0.30), vec3(0.085, 0.20, 0.46), smoothstep(-0.05, 0.62, sqrt(up)));
    c += vec3(1.0, 0.55, 0.22) * (pow(sun, 6.0) * 0.30 + pow(sun, 90.0) * 0.9);
    return d.z < 0.0 ? mix(c, vec3(0.22, 0.16, 0.10), min(1.0, -d.z * 6.0)) : c;
}
vec3 film(vec3 c)
{
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    return pow(c, vec3(1.0 / 2.2));
}

void main()
{
    vec3 to_eye = normalize(u_eye - v_world), p = v_place, n = normalize(v_normal), base = vec3(0.5);
    float kind = v_kind.x, cut = v_kind.y, gloss = 0.25, rough = 0.0, metal = 0.0; // gloss: how strong it mirrors. rough: bumps of broken stone
    if (kind > 7.5) // the sky
    {
        vec3 d = -to_eye, c = sky(d);
        float puffs = d.z > 0.01 ? smoothstep(0.50, 0.78, cloud(vec3(d.xy / (d.z + 0.16) * 1.1, 3.0) + cloud(vec3(d.xy / (d.z + 0.16) * 3.0, 1.0)) * 0.6)) : 0.0;
        gl_FragColor = vec4(film(mix(c, vec3(1.0, 0.72, 0.50) * (0.75 + 0.5 * pow(max(0.0, -dot(d, u_sun)), 3.0)), puffs * 0.75 * smoothstep(0.01, 0.12, d.z))), 1.0);
        return;
    }
    if (kind < 0.5) // marble
    {
        float vein = 1.0 - abs(sin(p.x * 1.3 + p.y * 0.9 + p.z * 0.7 + 7.0 * cloud(p * 0.8)));
        base = mix(vec3(0.74, 0.69, 0.61), vec3(0.26, 0.25, 0.28), pow(vein, 9.0) * 0.65);
        base *= mix(0.86 + 0.2 * cloud(p * 2.0), 0.92 + 0.12 * noise(p * 22.0), cut);
        base = mix(base, base * vec3(0.93, 0.80, 0.62), (1.0 - cut) * smoothstep(0.45, 0.75, cloud(p * 0.55 + 4.0)) * 0.7);
        rough = cut;
        gloss = mix(0.35, 0.12, cut);
    }
    else if (kind < 1.5) // the urn: black figures on clay
    {
        base = vec3(0.62, 0.23, 0.09) * (0.85 + 0.3 * cloud(p * 3.0));
        float a = atan(p.y, p.x) / 6.2831853, z = p.z;
        float black = step(abs(z - 2.30), 0.035) + step(abs(z - 1.18), 0.03) + step(z, 0.22) + step(2.62, z);
        vec2 q = vec2(fract(a * 24.0), (z - 1.95) / 0.27); // a meander
        if (q.y > 0.0 && q.y < 1.0) black += step(q.y, 0.14) + step(0.86, q.y) + step(q.x, 0.14) * step(0.14, q.y) + step(abs(q.y - 0.5), 0.09) * step(0.32, q.x) + step(abs(q.x - 0.40), 0.08) * step(0.5, q.y) * step(q.y, 0.72);
        float ray = abs(fract(a * 20.0) - 0.5) * 2.0;
        black += step(0.28, z) * step(ray, 1.0 - (z - 0.28) / 0.55) * step(z, 0.83);
        float wave = sin(a * 6.2831853 * 14.0) * 0.07;
        black += step(abs(z - 1.52 - wave), 0.035) + step(length(vec2((fract(a * 14.0 + 0.25) - 0.5) * 0.5, z - 1.52 + wave * 1.2)), 0.045);
        base = mix(mix(base, vec3(0.035, 0.025, 0.02), min(1.0, black)), vec3(0.55, 0.20, 0.09) * (0.8 + 0.35 * noise(p * 30.0)), cut);
        gloss = mix(0.75, 0.06, cut);
        rough = cut * 0.6;
    }
    else if (kind < 2.5) // a watermelon, long along x
    {
        float r = length(p / vec3(1.5, 1.12, 1.12)), a = atan(p.z, p.y) / 6.2831853;
        float stripe = abs(fract(a * 9.0 + 0.22 * (cloud(p * vec3(3.0, 2.0, 2.0)) - 0.5) * 2.0) - 0.5) * 2.0;
        vec3 skin = mix(vec3(0.020, 0.085, 0.022), vec3(0.14, 0.31, 0.055), smoothstep(0.42, 0.66, stripe + 0.35 * (noise(p * vec3(5.0, 14.0, 14.0)) - 0.5)));
        vec3 flesh = mix(vec3(0.90, 0.075, 0.075), vec3(0.72, 0.03, 0.05), smoothstep(0.2, 0.75, cloud(p * 2.6)));
        flesh *= 0.9 + 0.2 * noise(p * 26.0);
        // seeds: one in each cell of a ring
        vec3 s = vec3(p.x / 0.27, a * 11.0, (r - 0.66) / 0.17);
        vec3 id = vec3(floor(s.x), floor(s.y), 0.0), f = vec3(fract(s.x) - 0.5, fract(s.y) - 0.5, s.z);
        f.xy += (vec2(hash(id), hash(id + 5.0)) - 0.5) * 0.45;
        f.z += (hash(id + 9.0) - 0.5) * 1.1;
        float seed = length(f * vec3(1.35, 2.3, 0.75));
        flesh = mix(vec3(0.018, 0.010, 0.008), flesh, smoothstep(0.24, 0.29, seed));
        flesh = mix(flesh, vec3(0.86, 0.90, 0.70), smoothstep(0.865, 0.925, r + 0.02 * noise(p * 6.0)));
        flesh = mix(flesh, vec3(0.10, 0.30, 0.06), smoothstep(0.962, 0.975, r));
        base = mix(skin, flesh, cut);
        gloss = mix(0.55, 0.42, cut);
        rough = cut * 0.12;
    }
    else if (kind < 3.5) // an orange, its axis along z
    {
        float r = length(p) / 0.85, wide = length(p.xy) / 0.85, a = atan(p.y, p.x) / 6.2831853 * 10.0, side = abs(fract(a) - 0.5) * 2.0;
        vec3 flesh = mix(vec3(0.95, 0.24, 0.008), vec3(1.0, 0.38, 0.03), noise(vec3(a * 9.0, r * 3.0, p.z * 8.0)));
        float skin2 = max(smoothstep(1.0 - 0.055 / max(wide, 0.08), 1.0, side), smoothstep(0.16, 0.07, wide));
        flesh = mix(flesh, vec3(0.95, 0.66, 0.34), skin2);
        flesh = mix(flesh, vec3(1.0, 0.86, 0.62), smoothstep(0.86, 0.90, r));
        flesh = mix(flesh, vec3(1.0, 0.30, 0.01), smoothstep(0.945, 0.965, r));
        base = mix(vec3(0.90, 0.20, 0.006) * (0.9 + 0.2 * cloud(p * 3.0)), flesh, cut);
        n = normalize(n + (1.0 - cut) * 0.16 * (vec3(noise(p * 24.0), noise(p * 24.0 + 9.0), noise(p * 24.0 + 21.0)) - 0.5));
        gloss = mix(0.5, 0.5, cut);
    }
    else if (kind < 4.5) // a coconut: hollow
    {
        float r = length(p) / 0.95, hair = noise(vec3(atan(p.y, p.x) * 22.0, atan(p.y, p.x) * 3.0, p.z * 2.5));
        vec3 shell = mix(vec3(0.085, 0.036, 0.014), vec3(0.30, 0.16, 0.07), hair), milk = vec3(0.93, 0.92, 0.87) * (0.95 + 0.08 * noise(p * 12.0));
        base = mix(milk, shell, smoothstep(0.885, 0.895, r));
        gloss = r > 0.89 ? 0.1 : 0.4;
        rough = r > 0.89 ? 0.5 : 0.0;
    }
    else if (kind < 5.5) // iron
    {
        base = vec3(0.22, 0.23, 0.26);
        metal = 1.0;
        gloss = 1.0;
    }
    else if (kind < 6.5) // the ground: paving, and dry earth farther away
    {
        float far = length(p.xy), ring = 1.6, row = floor(far / ring), a = (atan(p.y, p.x) / 6.2831853 + 0.5) * max(1.0, floor(row * 6.0 + 4.0)) + row * 0.37;
        float gap = min(abs(fract(far / ring) - 0.5) * -2.0 + 1.0, (0.5 - abs(fract(a) - 0.5)) * 2.0);
        vec3 stone = vec3(0.36, 0.29, 0.21) * (0.80 + 0.3 * hash(vec3(row, floor(a), 1.0))) * (0.8 + 0.4 * cloud(p * 1.7));
        stone *= mix(0.45, 1.0, smoothstep(0.015, 0.05, gap));
        vec3 earth = mix(vec3(0.30, 0.20, 0.10), vec3(0.15, 0.17, 0.05), smoothstep(0.4, 0.62, cloud(p * 0.16))) * (0.75 + 0.5 * cloud(p * 1.1));
        base = mix(stone, earth, smoothstep(14.2, 14.6, far + 0.6 * cloud(p)));
        gloss = 0.08;
    }
    else // wood of the table
    {
        float board = floor(p.y / 0.75), grain = cloud(vec3(p.x * 0.6 + board * 9.0, p.y * 7.0, p.z * 7.0));
        base = mix(vec3(0.16, 0.06, 0.022), vec3(0.34, 0.15, 0.055), grain) * (0.8 + 0.3 * hash(vec3(board, 3.0, 1.0)));
        base *= mix(0.35, 1.0, smoothstep(0.0, 0.025, 0.5 - abs(fract(p.y / 0.75) - 0.5)));
        gloss = 0.35;
    }
    if (rough > 0.0) // broken stone is not flat
    {
        vec3 q = v_world * 0.0 + p * 7.0;
        vec3 bump = vec3(noise(q), noise(q + 17.0), noise(q + 31.0)) + 0.6 * vec3(noise(q * 3.1), noise(q * 3.1 + 17.0), noise(q * 3.1 + 31.0)) - 0.8;
        n = normalize(n + bump * 0.55 * rough);
    }

    float diffuse = max(0.0, -dot(n, u_sun)), shade = 0.0, open = 0.0;
    vec2 at = v_light.xy / u_texel - 0.5, part = fract(at), start = (floor(at) - 0.5) * u_texel;
    float depth = v_light.z - (0.0006 + 0.0018 * (1.0 - max(0.0, -dot(normalize(v_normal), u_sun))));
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
    {
        float w = (x == 0 ? 1.0 - part.x : x == 3 ? part.x : 1.0) * (y == 0 ? 1.0 - part.y : y == 3 ? part.y : 1.0);
        shade += w * step(depth, depth_of(texture2D(u_map, start + vec2(float(x), float(y)) * u_texel)));
    }
    shade /= 9.0;
    if (any(greaterThan(abs(v_light.xy - 0.5), vec2(0.495)))) shade = 1.0;

    // how much of the sky is hidden
    vec3 from = v_world + normalize(v_normal) * 0.15, a = (from.x * u_above[0] + from.y * u_above[1] + from.z * u_above[2] + u_above[3]).xyz;
    float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    for (int i = 0; i < 12; i++)
    {
        float r = sqrt((float(i) + 0.5) / 12.0), t = turn + float(i) * 2.3999632;
        open += 1.0 - step(0.0, a.z - 0.0008 - depth_of(texture2D(u_map2, a.xy + vec2(cos(t), sin(t)) * r * 0.035))) * (1.0 - 0.45 * r);
    }
    open = open / 12.0;
    if (any(greaterThan(abs(a.xy - 0.5), vec2(0.46)))) open = 1.0;

    vec3 warm = vec3(2.25, 1.55, 0.95), light = mix(vec3(0.17, 0.12, 0.085), vec3(0.20, 0.27, 0.42), n.z * 0.5 + 0.5) * open;
    vec3 color = base * (1.0 - metal) * (light + warm * diffuse * shade);
    float facing = max(0.0, dot(n, to_eye));
    vec3 f0 = mix(vec3(0.04), base, metal), mirror = f0 + (1.0 - f0) * pow(1.0 - facing, 5.0) * (metal > 0.5 ? 1.0 : 0.6), h = normalize(to_eye - u_sun);
    color += mirror * gloss * (sky(reflect(-to_eye, n)) * mix(open, 1.0, 0.3) + warm * pow(max(0.0, dot(n, h)), mix(30.0, 140.0, gloss)) * 9.0 * shade * step(0.001, diffuse));
    float fog = 1.0 - exp(-max(0.0, length(u_eye - v_world) - 26.0) * 0.0085);
    gl_FragColor = vec4(film(mix(color, sky(normalize(vec3(-to_eye.xy, max(0.02, -to_eye.z)))), fog)), 1.0);
}
