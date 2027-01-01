// The guardian, the castle and the studio. Every material is made of numbers and goes on inside a piece. Alpha: how much it glows (shd_fr_glow)
precision highp float;

uniform vec3 u_sun;         // where the light goes
uniform vec3 u_suncolor;
uniform vec3 u_low;         // light from below and from above
uniform vec3 u_high;
uniform vec3 u_eye;
uniform vec4 u_mood;        // sky (0 evening, 1 day, 2 studio), time, heat of the guardian's inside, fog
uniform vec4 u_lamp;        // a light without shadows: place, strength
uniform vec3 u_lampcolor;
uniform float u_texel;
uniform vec4 u_above[4];
uniform sampler2D u_map;
uniform sampler2D u_map2;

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
vec3 bumps(vec3 q) { return vec3(noise(q), noise(q + 17.0), noise(q + 31.0)) - 0.5; }
// the nearest and the second nearest point of a grid: crystals
vec4 cells(vec3 p)
{
    vec3 i = floor(p - 0.5), f = p - i, best = vec3(0.0);
    float near = 9.0, next = 9.0;
    for (int k = 0; k < 8; k++)
    {
        vec3 g = vec3(mod(float(k), 2.0), mod(floor(float(k) * 0.5), 2.0), floor(float(k) * 0.25)), id = i + g;
        vec3 o = g + 0.5 + 0.36 * (2.0 * fract(vec3(0.0, 7.31, 3.77) + hash(id) * vec3(1.0, 17.0, 59.0)) - 1.0) - f;
        float l = dot(o, o);
        if (l < near)
        {
            next = near;
            near = l;
            best = id;
        }
        else next = min(next, l);
    }
    return vec4(best, sqrt(next) - sqrt(near));
}
vec3 sky(vec3 d)
{
    float up = max(0.0, d.z), sun = max(0.0, -dot(d, u_sun));
    vec3 c;
    if (u_mood.x < 0.5) // the sun goes down
    {
        c = mix(vec3(0.95, 0.34, 0.11), vec3(0.34, 0.15, 0.25), smoothstep(0.0, 0.22, up));
        c = mix(c, vec3(0.035, 0.055, 0.16), smoothstep(0.10, 0.62, up));
        c += vec3(1.0, 0.42, 0.12) * (pow(sun, 5.0) * 0.55 + pow(sun, 40.0) * 0.8);
    }
    else if (u_mood.x < 1.5)
    {
        c = mix(vec3(0.62, 0.74, 0.86), vec3(0.10, 0.27, 0.62), smoothstep(-0.02, 0.60, sqrt(up) * 0.9));
        c += vec3(1.0, 0.80, 0.50) * (pow(sun, 8.0) * 0.25 + pow(sun, 120.0) * 1.2);
    }
    else // a studio: dark, with a large white lamp on the left and a narrow one on the right
    {
        float l = fade(0.35, 0.0, abs(d.x + 0.62)) * fade(0.55, 0.15, abs(d.z - 0.45)) * fade(0.35, -0.2, d.y);
        float r = fade(0.10, 0.03, abs(d.x - 0.80)) * fade(0.7, 0.3, abs(d.z - 0.3));
        c = vec3(0.020, 0.026, 0.042) + vec3(1.0, 0.94, 0.86) * 2.6 * l + vec3(0.45, 0.65, 1.0) * 2.0 * r;
    }
    return d.z < 0.0 ? mix(c, u_low * 0.7, min(1.0, -d.z * 6.0)) : c;
}
vec3 backdrop(vec3 d) // the sky with clouds and mountains
{
    vec3 c = sky(d);
    if (u_mood.x > 1.5) return mix(vec3(0.060, 0.072, 0.105), vec3(0.010, 0.012, 0.020), smoothstep(0.0, 0.55, length(vec2(d.x * 0.8, d.z - 0.05))));
    float sun = max(0.0, -dot(d, u_sun));
    vec2 at = d.xy / (max(d.z, 0.0) + 0.13);
    float puffs = smoothstep(0.46, 0.80, cloud(vec3(at * 0.95 + u_mood.y * 0.012, 3.0)) + 0.35 * cloud(vec3(at * 3.3, 1.0 + u_mood.y * 0.02)) - 0.08);
    vec3 lit = u_mood.x < 0.5 ? mix(vec3(0.24, 0.11, 0.20), vec3(1.25, 0.42, 0.16), pow(sun, 2.0) * 0.8 + 0.25 * fade(0.5, 0.0, d.z)) : vec3(0.98, 0.95, 0.92) * (0.80 + 0.3 * pow(sun, 3.0));
    c = mix(c, lit, puffs * 0.82 * smoothstep(0.02, 0.16, d.z));
    vec2 way = normalize(d.xy);
    float far = 0.050 + 0.075 * cloud(vec3(way * 5.0, 2.0)) + 0.018 * noise(vec3(way * 34.0, 5.0)), close = 0.012 + 0.060 * cloud(vec3(way * 7.0, 9.0)) + 0.010 * noise(vec3(way * 50.0, 5.0));
    vec3 haze = sky(normalize(vec3(d.xy, 0.03)));
    vec3 rock = u_mood.x < 0.5 ? vec3(0.085, 0.055, 0.105) : vec3(0.20, 0.27, 0.33);
    c = mix(c, mix(rock, haze, 0.50 - 2.0 * (d.z - 0.05)), fade(0.0015, -0.0015, d.z - far));
    c = mix(c, mix(rock * (u_mood.x < 0.5 ? vec3(0.5) : vec3(0.55, 0.72, 0.40)), haze, 0.28), fade(0.0015, -0.0015, d.z - close));
    return c;
}
vec3 film(vec3 c)
{
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    return pow(c, vec3(1.0 / 2.2));
}

void main()
{
    vec3 to_eye = normalize(u_eye - v_world), p = v_place, n = normalize(v_normal), base = vec3(0.5), shine = vec3(0.0);
    float kind = v_kind.x, cut = v_kind.y, gloss = 0.25, rough = 0.0, metal = 0.0, sharp = 60.0, glow = 0.0, dark = 1.0;
    if (kind > 7.5 && kind < 8.5)
    {
        gl_FragColor = vec4(film(backdrop(-to_eye)), 0.0);
        return;
    }
    vec3 flat_n = n;
    if (kind < 20.5) // the guardian: old stone and bronze, and inside it is still melted
    {
        float spots = cloud(p * 1.6), wet = smoothstep(0.50, 0.72, cloud(vec3(p.xy * 3.0, p.z * 0.5) + 9.0));
        vec3 stone = mix(vec3(0.235, 0.225, 0.215), vec3(0.36, 0.33, 0.29), spots) * (0.78 + 0.35 * noise(p * 14.0));
        stone = mix(stone, vec3(0.10, 0.095, 0.10), wet * 0.55);
        stone = mix(stone, vec3(0.13, 0.17, 0.05), smoothstep(0.52, 0.70, cloud(p * 1.1 + 20.0)) * smoothstep(0.1, 0.8, n.z) * 0.8);
        vec3 bronze = mix(vec3(0.42, 0.24, 0.085), vec3(0.10, 0.25, 0.20), smoothstep(0.45, 0.66, cloud(p * 2.3 + 3.0)) * 0.85) * (0.75 + 0.4 * noise(p * 9.0));
        float plate = smoothstep(0.4, 0.6, v_kind.z);
        base = mix(stone, bronze, plate);
        dark = mix(1.0, v_kind.w, 0.92);
        metal = plate * 0.65 * (1.0 - cut);
        gloss = mix(0.22, 0.75, plate);
        n = normalize(n + bumps(p * 6.0) * mix(0.34, 0.14, plate) + bumps(p * 21.0) * 0.20);
        if (cut > 0.5)
        {
            float skin = cloud(p * 2.4 + 5.0) * 0.65 + noise(p * 9.0) * 0.35, hot = u_mood.z;
            float fire = smoothstep(0.68 - 0.40 * hot, 0.90 - 0.26 * hot, skin);
            base = mix(vec3(0.055, 0.045, 0.045), vec3(0.03, 0.01, 0.01), fire);
            shine = mix(vec3(0.9, 0.055, 0.004), vec3(2.5, 0.60, 0.045), fire * fire) * fire * (0.35 + 0.65 * hot);
            glow = fire * min(0.6, 0.12 + 0.5 * hot);
            rough = 1.0;
            metal = 0.0;
            dark = 1.0;
            gloss = 0.3;
        }
    }
    else if (kind < 21.5) // a geode: rock, rings of agate, and crystals
    {
        float r = length(p) + 0.10 * (cloud(p * 1.7) - 0.5), bands = sin(r * 62.0 + 7.0 * cloud(p * 1.3));
        vec3 rock = mix(vec3(0.20, 0.145, 0.105), vec3(0.37, 0.30, 0.23), cloud(p * 3.0)) * (0.7 + 0.5 * noise(p * 17.0));
        vec3 agate = mix(mix(vec3(0.30, 0.20, 0.50), vec3(0.80, 0.78, 0.90), smoothstep(-0.3, 0.6, bands)), vec3(0.13, 0.20, 0.48), fade(1.44, 1.28, r) * 0.6);
        vec4 c = cells(p * 6.2);
        vec3 turned = normalize(vec3(hash(c.xyz + 3.0), hash(c.xyz + 13.0), hash(c.xyz + 23.0)) - 0.5);
        float deep = smoothstep(0.45, 1.25, r), inside = fade(1.27, 1.235, r);
        vec3 crystal = mix(vec3(0.17, 0.022, 0.42), vec3(0.58, 0.32, 0.92), hash(c.xyz + 7.0) * 0.6 + 0.4 * deep) * (0.55 + 0.6 * smoothstep(0.0, 0.22, c.w));
        base = mix(mix(rock, agate, fade(1.505, 1.485, r)), crystal, inside);
        if (r > 1.49) n = normalize(n + bumps(p * 5.0) * 0.6 + bumps(p * 15.0) * 0.35);
        n = normalize(mix(n, normalize(n + turned * 1.05), inside));
        gloss = r > 1.49 ? 0.12 : mix(0.75, 2.2, inside);
        sharp = mix(60.0, 26.0, inside);
        float spark = pow(max(0.0, dot(reflect(-to_eye, n), normalize(vec3(-0.62, -0.35, 0.60)))), 24.0) * inside;
        shine = crystal * inside * (0.10 + 0.25 * pow(1.0 - max(0.0, dot(n, to_eye)), 2.0)) + vec3(0.95, 0.80, 1.0) * spark * 1.6;
        glow = min(1.0, spark * 1.2);
    }
    else if (kind < 23.5) // blocks of stone: 22 a round tower, 23 a straight wall
    {
        float row = floor(p.z / 0.6), around = kind < 22.5 ? atan(p.y, p.x) / 6.2831853 * 28.0 : p.x / 0.62, side = kind < 22.5 ? 0.80 : 0.62;
        float col = around + 0.5 * mod(row, 2.0), id = floor(col);
        vec2 edge = vec2((0.5 - abs(fract(col) - 0.5)) * side, (0.5 - abs(fract(p.z / 0.6) - 0.5)) * 0.6);
        float gap = min(edge.x, edge.y) + 0.030 * (noise(p * 7.0) - 0.5), one = hash(vec3(id, row, 2.0));
        float top = step(0.7, abs(flat_n.z)) * (1.0 - cut);
        vec3 stone = mix(vec3(0.40, 0.34, 0.27), vec3(0.55, 0.47, 0.36), one) * (0.78 + 0.34 * cloud(p * 3.1)) * (0.90 + 0.2 * noise(p * 19.0));
        stone = mix(stone, vec3(0.30, 0.30, 0.31), step(0.80, hash(vec3(id, row, 5.0))) * 0.6);
        stone = mix(stone, stone * vec3(0.42, 0.50, 0.26), smoothstep(0.50, 0.66, cloud(p * vec3(0.9, 0.9, 0.35) + 2.0)) * fade(5.5, 0.5, p.z) * 0.85);
        vec3 wall = mix(vec3(0.20, 0.17, 0.14), stone, max(top, smoothstep(0.012, 0.040, gap)));
        if (kind < 22.5 && cut < 0.5) // windows
        {
            float w = around / 28.0 * 5.0 + floor(p.z / 4.2) * 0.5 + 0.13, x = (fract(w) - 0.5) * 5.0, z = mod(p.z, 4.2) - 2.4;
            float hole = max(abs(x) - 0.24, z > 0.45 ? length(vec2(x, z - 0.45)) - 0.24 : -0.6 - z) * step(5.0, p.z);
            if (p.z > 5.0 && p.z < 12.2)
            {
                wall = mix(vec3(0.62, 0.54, 0.42), wall, smoothstep(0.08, 0.11, hole));
                wall = mix(vec3(0.020, 0.016, 0.014), wall, smoothstep(-0.01, 0.01, hole));
            }
        }
        base = mix(wall, vec3(0.60, 0.52, 0.41) * (0.75 + 0.4 * cloud(p * 4.0)), cut);
        n = normalize(n + (vec3(one, hash(vec3(id, row, 8.0)), hash(vec3(id, row, 11.0))) - 0.5) * 0.16 * (1.0 - cut) + bumps(p * 9.0) * 0.26);
        rough = cut * 0.8;
        gloss = 0.10;
    }
    else if (kind < 24.5) // the roof
    {
        float way = length(p.xy), row = floor(p.z / 0.30), a = atan(p.y, p.x) / 6.2831853 * 44.0 + 0.5 * mod(row, 2.0), low = fract(p.z / 0.30), x = fract(a) - 0.5;
        float one = hash(vec3(floor(a), row, 1.0)), edge = low - 0.10 - 0.9 * x * x;
        base = mix(vec3(0.045, 0.085, 0.17), vec3(0.105, 0.19, 0.31), one) * (0.8 + 0.4 * noise(p * 9.0)) * smoothstep(-0.02, 0.16, edge) * fade(0.50, 0.46, abs(x));
        base = mix(base + 0.012, vec3(0.34, 0.20, 0.095) * (0.7 + 0.5 * noise(p * vec3(14.0, 14.0, 2.0))), cut);
        n = normalize(n + vec3((one - 0.5) * 0.18, (hash(vec3(floor(a), row, 4.0)) - 0.5) * 0.18, 0.0));
        gloss = mix(0.45, 0.1, cut);
    }
    else if (kind < 25.5) // white porcelain with blue flowers, gold where it was broken
    {
        float a = atan(p.y, p.x) / 6.2831853, z = p.z, blue = 0.0;
        blue += step(abs(z - 0.20), 0.03) + step(abs(z - 3.62), 0.03) + step(abs(z - 3.10), 0.022) + step(abs(z - 1.02), 0.022) + step(3.93, z) * step(z, 4.03);
        float leaf = abs(fract(a * 14.0) - 0.5) * 2.0, t = (z - 0.26) / 0.70; // pointed leaves at the foot
        if (t > 0.0 && t < 1.0)
        {
            float l = leaf - (1.0 - t * t);
            blue += fade(0.03, 0.0, abs(l + 0.06) - 0.05) + fade(0.02, 0.0, l + 0.42) * 0.75;
        }
        float s = (z - 3.36) / 0.20; // waves at the neck
        if (abs(s) < 1.0) blue += fade(0.10, 0.02, abs(s * 0.55 - 0.42 * sin(a * 6.2831853 * 12.0)) - 0.10);
        vec2 q = vec2((fract(a * 5.0) - 0.5) * 1.75, z - 2.08); // five large flowers, with stems between them
        float b = atan(q.y, q.x), r = length(q), petal = 0.52 + 0.13 * abs(cos(b * 4.0)), small = 0.27 + 0.06 * abs(cos(b * 4.0 + 1.57));
        blue += fade(0.02, 0.0, abs(r - petal) - 0.018) + fade(0.02, 0.0, r - petal) * (0.28 + 0.45 * smoothstep(0.25, petal, r)) * step(0.06, abs(sin(b * 4.0)));
        blue += fade(0.02, 0.0, abs(r - small) - 0.014) + fade(0.02, 0.0, r - 0.11);
        vec2 k = vec2((fract(a * 5.0 + 0.5) - 0.5) * 1.75, z - 2.08);
        float stem = abs(k.x - 0.16 * sin(k.y * 5.0));
        blue += fade(0.02, 0.0, stem - 0.018) * step(abs(k.y), 0.82);
        vec2 m = vec2(abs(k.x - 0.16 * sin(k.y * 5.0)) - 0.17, (fract(k.y * 2.4) - 0.5) / 2.4 - k.x * 0.25);
        blue += fade(0.02, 0.0, length(m * vec2(0.62, 1.5)) - 0.072) * step(abs(k.y), 0.80) * 0.8;
        blue = clamp(blue, 0.0, 1.0) * (0.78 + 0.35 * noise(p * 6.0));
        base = mix(vec3(0.80, 0.82, 0.84), vec3(0.018, 0.055, 0.34), min(1.0, blue));
        gloss = 1.0;
        sharp = 320.0;
        if (cut > 0.5)
        {
            base = vec3(1.0, 0.66, 0.22);
            metal = 1.0;
            sharp = 40.0;
            n = normalize(n + bumps(p * 16.0) * 0.5);
            shine = vec3(0.9, 0.34, 0.035) * u_mood.z * 0.5;
            glow = min(0.7, u_mood.z * 0.45);
        }
    }
    else if (kind < 26.5) // the gold between the pieces
    {
        if (p.z > u_mood.w) discard; // it rises from the foot
        base = vec3(1.0, 0.66, 0.22);
        metal = 1.0;
        gloss = 1.0;
        shine = vec3(0.9, 0.34, 0.035) * u_mood.z * 0.5;
        glow = min(0.7, u_mood.z * 0.45);
    }
    else if (kind < 27.5) // the guardian's place: large old stones
    {
        float far = length(p.xy), ring = 2.3, row = floor(far / ring), a = (atan(p.y, p.x) / 6.2831853 + 0.5) * max(1.0, floor(row * 5.0 + 5.0)) + row * 0.37;
        float gap = min((0.5 - abs(fract(far / ring) - 0.5)) * ring, (0.5 - abs(fract(a) - 0.5)) * 1.4) + 0.05 * (noise(p * 4.0) - 0.5), one = hash(vec3(row, floor(a), 1.0));
        vec3 stone = mix(vec3(0.19, 0.18, 0.18), vec3(0.31, 0.28, 0.25), one) * (0.62 + 0.75 * cloud(p * 1.5)) * (0.85 + 0.3 * noise(p * 13.0));
        vec3 moss = vec3(0.075, 0.10, 0.030) * (0.6 + 0.8 * noise(p * 11.0));
        base = mix(moss, stone, smoothstep(0.015, 0.075, gap));
        base = mix(base, moss * 1.25, smoothstep(0.50, 0.66, cloud(p * 0.45 + 4.0)) * 0.75);
        base = mix(base, moss * (0.7 + 0.7 * cloud(p * 0.3)), smoothstep(20.0, 24.0, far + 5.0 * cloud(p * 0.35)));
        n = normalize(n + bumps(p * 3.0) * 0.14 + bumps(p * 11.0) * 0.20 + (vec3(one, fract(one * 7.0), 0.5) - 0.5) * 0.07);
        gloss = 0.35 * smoothstep(0.45, 0.60, cloud(p * 0.7 + 11.0)) + 0.10;
        if (abs(flat_n.z) < 0.5) base *= 0.9;
    }
    else if (kind < 28.5) // grass, with a trodden way
    {
        float long_ = noise(vec3(p.xy * 9.0, 1.0)) * 0.5 + noise(vec3(p.xy * 26.0, 3.0)) * 0.5, big = cloud(vec3(p.xy * 0.14, 2.0));
        base = mix(vec3(0.065, 0.135, 0.022), vec3(0.185, 0.235, 0.050), big) * (0.45 + 1.0 * long_);
        base = mix(base, vec3(0.30, 0.23, 0.14) * (0.7 + 0.5 * long_), smoothstep(0.50, 0.66, cloud(vec3(p.xy * 0.35, 7.0)) + 0.16 * fade(4.0, 0.0, abs(p.x + 1.5 * sin(p.y * 0.2)))) * step(p.y, -1.5) * 0.85);
        n = normalize(n + vec3(noise(vec3(p.xy * 17.0, 1.0)) - 0.5, noise(vec3(p.xy * 17.0, 9.0)) - 0.5, 0.0) * 0.55);
        gloss = 0.05;
    }
    else if (kind < 29.5) // the studio's floor and its block of dark stone
    {
        float vein = 1.0 - abs(sin(p.x * 1.1 + p.y * 0.7 + p.z * 1.3 + 6.0 * cloud(p * 0.7)));
        base = vec3(0.020, 0.022, 0.030) + vec3(0.16, 0.13, 0.085) * pow(vein, 26.0) * step(0.5, v_kind.w);
        gloss = 0.9;
        sharp = 200.0;
    }
    else if (kind < 30.5) // iron
    {
        base = vec3(0.16, 0.16, 0.17) * (0.7 + 0.5 * cloud(p * 5.0));
        n = normalize(n + bumps(p * 7.0) * 0.35);
        metal = 0.8;
        gloss = 0.55;
        sharp = 30.0;
    }
    else // trees
    {
        base = mix(vec3(0.020, 0.055, 0.018), vec3(0.060, 0.120, 0.030), noise(p * 4.0) * noise(p * 15.0) * 2.0);
        n = normalize(n + bumps(p * 5.0) * 1.3);
        gloss = 0.03;
    }
    if (rough > 0.0) n = normalize(n + (bumps(p * 7.0) + 0.6 * bumps(p * 22.0)) * 0.95 * rough);

    float diffuse = max(0.0, -dot(n, u_sun)), shade = 0.0, open = 0.0;
    vec2 at = v_light.xy / u_texel - 0.5, part = fract(at), start = (floor(at) - 0.5) * u_texel;
    float depth = v_light.z - (0.0007 + 0.0022 * (1.0 - max(0.0, -dot(flat_n, u_sun))));
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
    {
        float w = (x == 0 ? 1.0 - part.x : x == 3 ? part.x : 1.0) * (y == 0 ? 1.0 - part.y : y == 3 ? part.y : 1.0);
        shade += w * step(depth, depth_of(texture2D(u_map, start + vec2(float(x), float(y)) * u_texel)));
    }
    shade /= 9.0;
    if (any(greaterThan(abs(v_light.xy - 0.5), vec2(0.495)))) shade = 1.0;

    vec3 from = v_world + flat_n * 0.15, a = (from.x * u_above[0] + from.y * u_above[1] + from.z * u_above[2] + u_above[3]).xyz;
    float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    for (int i = 0; i < 12; i++)
    {
        float r = sqrt((float(i) + 0.5) / 12.0), t = turn + float(i) * 2.3999632;
        open += 1.0 - step(0.0, a.z - 0.0008 - depth_of(texture2D(u_map2, a.xy + vec2(cos(t), sin(t)) * r * 0.035))) * (1.0 - 0.45 * r);
    }
    open = open / 12.0;
    if (any(greaterThan(abs(a.xy - 0.5), vec2(0.46)))) open = 1.0;

    vec3 light = mix(u_low, u_high, n.z * 0.5 + 0.5) * open * dark, to_lamp = u_lamp.xyz - v_world;
    float away = length(to_lamp);
    vec3 lamp = u_lampcolor * u_lamp.w * max(0.0, dot(n, to_lamp / away) * 0.8 + 0.2) / (1.0 + away * away * 0.045);
    vec3 color = base * (1.0 - metal) * (light + (u_suncolor * diffuse * shade + lamp) * mix(dark, 1.0, 0.5));
    float facing = max(0.0, dot(n, to_eye));
    vec3 f0 = mix(vec3(0.04), base, metal), mirror = f0 + (1.0 - f0) * pow(1.0 - facing, 5.0) * (metal > 0.5 ? 1.0 : 0.6), h = normalize(to_eye - u_sun);
    color += mirror * gloss * (sky(reflect(-to_eye, n)) * mix(open, 1.0, 0.3) * dark + lamp * 0.5 + u_suncolor * pow(max(0.0, dot(n, h)), sharp) * (sharp * 0.05 + 2.0) * shade * step(0.001, diffuse));
    color += shine;
    if (u_mood.x < 1.5)
    {
        float fog = 1.0 - exp(-max(0.0, length(u_eye - v_world) - 22.0) * u_mood.w);
        color = mix(color, sky(normalize(vec3(-to_eye.xy, 0.03))), fog);
        glow *= 1.0 - fog;
    }
    else if (kind > 28.5 && kind < 29.5) color = mix(color, backdrop(normalize(vec3(-to_eye.x, 1.0, 0.0))) * 0.9, smoothstep(9.0, 34.0, length(v_world.xy)));
    gl_FragColor = vec4(film(color), glow);
}
