// The demo's look: up to 32 pieces in one draw call, each with its own matrix. The alpha of the colour is the piece's number in its group
// (FractureMesh(models, 32)); its red says outside (1) or face of a cut (0)
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;

uniform vec4 u_matrices[128];    // 32 matrices of 4
uniform vec4 u_pieces[32];       // where the piece's centre was in the whole model, and its material
uniform float u_last;            // 31, or 0 for a single model
uniform vec4 u_light[4];         // the world -> place in the shadow map and depth

varying vec3 v_normal;
varying vec3 v_turned;           // the normal in the model
varying vec3 v_place;            // in the whole model, wherever the piece is now: marble veins go on inside
varying vec3 v_world;
varying vec3 v_light;            // place in the shadow map, depth
varying vec4 v_kind;             // material, face of a cut

void main()
{
    int i = int(min(floor(in_Colour.a * 255.0 + 0.5), u_last));
    vec4 a = u_matrices[i * 4], b = u_matrices[i * 4 + 1], c = u_matrices[i * 4 + 2], d = u_matrices[i * 4 + 3];
    vec3 world = in_Position.x * a.xyz + in_Position.y * b.xyz + in_Position.z * c.xyz + d.xyz;
    v_normal = in_Normal.x * a.xyz + in_Normal.y * b.xyz + in_Normal.z * c.xyz;
    v_turned = in_Normal;
    v_place = in_Position + u_pieces[i].xyz;
    v_world = world;
    v_kind = vec4(u_pieces[i].w, 1.0 - in_Colour.r, in_TextureCoord);
    v_light = (world.x * u_light[0] + world.y * u_light[1] + world.z * u_light[2] + u_light[3]).xyz;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(world, 1.0);
}
