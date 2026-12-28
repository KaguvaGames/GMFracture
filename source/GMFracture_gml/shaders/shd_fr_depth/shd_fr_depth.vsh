// The shadow maps: the same pieces as shd_fr_show, only their depth. A shader of its own, because Direct3D computes both sides of an `if`
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;

uniform vec4 u_matrices[128];
uniform float u_last;
uniform vec4 u_light[4];

varying float v_depth;

void main()
{
    int i = int(min(floor(in_Colour.a * 255.0 + 0.5), u_last));
    vec3 world = in_Position.x * u_matrices[i * 4].xyz + in_Position.y * u_matrices[i * 4 + 1].xyz + in_Position.z * u_matrices[i * 4 + 2].xyz + u_matrices[i * 4 + 3].xyz;
    v_depth = world.x * u_light[0].z + world.y * u_light[1].z + world.z * u_light[2].z + u_light[3].z;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(world, 1.0);
}
