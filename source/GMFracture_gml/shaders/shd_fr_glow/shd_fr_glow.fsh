// What glows (alpha) and what is nearly white, made wide and soft. u_step: the direction, 0 for the first pass, which picks it out
precision mediump float;
uniform vec2 u_step;
uniform vec2 u_pick; // how much of the alpha, how much of the white
varying vec2 v_uv;
vec3 pick(vec2 at)
{
    vec4 c = texture2D(gm_BaseTexture, at);
    return c.rgb * clamp(c.a * u_pick.x + max(0.0, max(c.r, max(c.g, c.b)) - 0.82) * u_pick.y, 0.0, 1.0);
}
void main()
{
    vec3 c = vec3(0.0);
    if (u_pick.x + u_pick.y > 0.0)
    {
        c = (pick(v_uv + u_step * vec2(-1.0, -1.0)) + pick(v_uv + u_step * vec2(1.0, -1.0)) + pick(v_uv + u_step * vec2(-1.0, 1.0)) + pick(v_uv + u_step)) * 0.25;
    }
    else
    {
        float all = 0.0;
        for (int i = -6; i <= 6; i++)
        {
            float w = exp(-float(i * i) / 14.0);
            c += texture2D(gm_BaseTexture, v_uv + u_step * float(i)).rgb * w;
            all += w;
        }
        c /= all;
    }
    gl_FragColor = vec4(c, 1.0);
}
