// A puff of dust: a soft ball, lighter where the sun is
precision mediump float;
varying vec4 v_color;
varying vec2 v_uv;
void main()
{
    vec2 p = v_uv * 2.0 - 1.0;
    float r = length(p), a = atan(p.y, p.x), edge = 0.78 + 0.12 * sin(a * 3.0 + v_color.b * 40.0) + 0.07 * sin(a * 7.0 + v_color.b * 90.0);
    gl_FragColor = vec4(v_color.rgb * (0.86 + 0.16 * (p.x * -0.4 - p.y)), v_color.a * smoothstep(edge, 0.0, r));
}
