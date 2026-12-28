precision highp float;
varying float v_depth;

void main()
{
    vec3 depth = fract(clamp(v_depth, 0.0, 0.9999) * vec3(1.0, 255.0, 65025.0)); // in three bytes
    gl_FragColor = vec4(depth - depth.yzz * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
}
