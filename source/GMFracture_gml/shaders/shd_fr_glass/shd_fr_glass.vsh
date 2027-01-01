// The same as shd_fr_show: up to 32 pieces in one call. It also passes on what the guardian's corners know: metal (green) and how open they are (blue)
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;

uniform vec4 u_matrices[128];
uniform vec4 u_pieces[32];
uniform float u_last;
uniform vec4 u_light[4];

varying vec3 v_normal;
varying vec3 v_place;
varying vec3 v_world;
varying vec3 v_light;
varying vec4 v_kind;             // material, face of a cut, metal, open

void main()
{
    int i = int(min(floor(in_Colour.a * 255.0 + 0.5), u_last));
    vec4 a = u_matrices[i * 4], b = u_matrices[i * 4 + 1], c = u_matrices[i * 4 + 2], d = u_matrices[i * 4 + 3];
    vec3 world = in_Position.x * a.xyz + in_Position.y * b.xyz + in_Position.z * c.xyz + d.xyz;
    v_normal = in_Normal.x * a.xyz + in_Normal.y * b.xyz + in_Normal.z * c.xyz;
    v_place = in_Position + u_pieces[i].xyz;
    v_world = world;
    v_kind = vec4(u_pieces[i].w, 1.0 - in_Colour.r, in_Colour.gb);
    v_light = (world.x * u_light[0] + world.y * u_light[1] + world.z * u_light[2] + u_light[3]).xyz;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(world, 1.0);
}
