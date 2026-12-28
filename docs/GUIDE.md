# GMFracture: the guide

A **model** is a number: a closed solid made of triangles, in memory. A **piece** is a model too, so it can be broken again. z goes up. Functions that fail return a negative `FractureError` (or `undefined`, or `[]`), and `fracture_last_error()` says why in words.

**Closed** means that every edge has two triangles: a box is closed, a flag is not. `fracture_model_get_info(model).closed` tells. Models that aren't closed can be cut too, but their pieces may have holes.

## Making a model

| | |
|---|---|
| `fracture_model_from_buffer(buffer, [corners], [offset], [layout])` | from triangles in a buffer, 3 corners each |
| `fracture_model_from_vbuff(vbuff, [layout])` | from a vertex buffer that is not frozen |
| `fracture_model_create_box(width, depth, height, [colour])` | a box around 0, 0, 0 |
| `fracture_model_create_lathe(outline, [sides], [colour], [smooth], [shape])` | a turned model: a vase, a column, a ball. `outline` is `[radius, z, radius, z...]`: it goes up on the outside and starts and ends at radius 0. A vase comes down again on the inside |

`layout` says where the parts of a corner are, in bytes. The default is `fracture_vertex_format()`: place, normal, colour, texture, 36 bytes.

```gml
// a format with only a place and a texture
model = fracture_model_from_vbuff(vbuff, { stride: 20, position: 0, normal: -1, color: -1, texture: 12 });
```

**The look of the inside:** `fracture_model_set_inside(model, colour, texture)`, before breaking. `texture` is how many times a texture repeats in one unit of length.

## Breaking

```gml
pieces = fracture_model_break(model, { count: 40, pattern: FracturePattern.Impact, x: _x, y: _y, z: _z, radius: 0.5 });
```

| Option | Default | |
|---|---|---|
| `count` | 20 | about how many pieces |
| `pattern` | `Even` | `Even`: stone. `Impact`: small pieces at a point, larger ones away from it. `Glass`: rings and rays around a point. `Bricks`: rows along the longest side |
| `seed` | 1 | another number, other pieces. The same number, the same pieces |
| `x`, `y`, `z` | 0 | the point of `Impact` and `Glass` |
| `nx`, `ny`, `nz` | | the side `Glass` looks to |
| `radius` | 1 | how large the damage is, for `Impact` and `Glass` |
| `split` | `true` | parts that don't touch become pieces of their own |
| `points` | | `[x, y, z, x, y, z...]`: one piece around each point, in place of a pattern |

- `fracture_model_break_async(model, options, callback)` works in the background and then calls `callback(pieces)`. In browsers the game stops for that moment.
- The model itself stays. Destroy it when you don't need it: `fracture_model_destroy(model)`, `fracture_models_destroy(pieces)`.
- **Best for speed:** break things before they are hit, while the level loads, and only swap the whole model for its pieces.

## Cutting

`fracture_model_slice(model, x, y, z, nx, ny, nz)` cuts along the plane through the point that looks to (nx, ny, nz). It returns `[front, back]`, two new models, with 0 for a side with nothing.

`fracture_model_separate(model)` returns the parts that don't touch each other, each as a model: a cut through a horseshoe leaves two of them on one side.

## Drawing

- **One piece:** `fracture_model_to_vbuff(piece, [part], [x, y, z])` makes a frozen vertex buffer. (x, y, z) becomes 0, 0, 0: use the centre of gravity, then your matrix turns the piece around it. `part` is `FracturePart.All`, `Outside` or `Inside`, to give the cut faces a texture of their own.
- **All of them:** `new FractureMesh(pieces)` puts them in one vertex buffer.

```gml
// Create
mesh = new FractureMesh(pieces);

// Draw
for (var _i = 0; _i < mesh.pieces; _i++)
{
    matrix_set(matrix_world, matrices[_i]);
    mesh.draw_piece(_i, texture);
}
matrix_set(matrix_world, matrix_build_identity());

// Clean Up
mesh.destroy();
```

It has `pieces` (how many), `centers[i]` (`[x, y, z]`) and `volumes[i]`. With hundreds of pieces, `new FractureMesh(pieces, 32)` and `draw_group(from, count)` draw 32 with one call: the alpha of the colour is the piece's number in its group, and your shader takes the matrix with that number. The demo's `shd_fr_show` does it.

## What falls, and what still stands: FractureLinks

Break a column in the middle: the upper half must fall, the lower must not. `FractureLinks` knows which pieces hold which.

```gml
links = new FractureLinks(pieces);
links.anchor(-99, -99, -9, 99, 99, 0.5);      // pieces with their centre in this box stand firmly

var _hit = links.hit(x, y, z, 0.8);           // damage: a ball around x, y, z
// _hit.loose:  the pieces that were hit
// _hit.groups: groups of pieces that nothing carries any more. Each falls as one
```

| | |
|---|---|
| `new FractureLinks(pieces, [least])` | faces smaller than the area `least` hold nothing |
| `anchor(x1, y1, z1, x2, y2, z2)` | |
| `hit(x, y, z, radius)`, `release(piece)` | both return `{ loose, groups }` |
| `fall()` | the groups that hang in the air now, for example after you changed `anchored[piece]` |
| `held[piece]`, `anchored[piece]`, `centers[piece]` | read them. `anchored` can be changed |

The numbers are places in the array that `fracture_model_break` returned.

## With GMJolt

A physics engine wants simple convex shapes. `fracture_model_write_hull` writes at most `most` corners (4 to 256) that take up nearly the same room.

```gml
/// A moving body for one piece. Place its centre of gravity at 0, 0, 0
function piece_body(_world, _piece)
{
    static _corners = buffer_create(48 * 12, buffer_fixed, 4);
    var _c = fracture_model_get_info(_piece).center;
    var _n = fracture_model_write_hull(_piece, 48, _c[0], _c[1], _c[2], _corners, 0);
    if (_n < 4) return -1;
    var _shape = jolt_shape_create_hull(_corners, 0, 12, _n);
    return _shape > 0 ? jolt_body_create(_world, _shape, JoltBody.Dynamic, _c[0], _c[1], _c[2], 0, 0, 0) : -1;
}
```

Then draw each piece with its body's matrix. What makes a scene good, from the demo's temple:

- Static bodies while the pieces still stand, moving ones when they come loose.
- A group from `FractureLinks` becomes **one** body with a compound shape, and splits when it hits the ground.
- Draw the whole model until the first hit.
- Break what a fast ball is **about** to touch, then slow the ball down a little: it goes through.

GMFracture doesn't need GMJolt: any physics that takes convex shapes works, and so does your own movement.

## Saving

| | |
|---|---|
| `fracture_save(pieces, path)` | returns a `FractureError` |
| `fracture_load(path)` | the pieces, `[]` after an error |
| `fracture_save_buffer(pieces)`, `fracture_load_buffer(buffer)` | the same with buffers. In browsers use `buffer_load_async` and `fracture_load_buffer` |

Neighbours and the inside's look are saved too.

## Asking and changing

| | |
|---|---|
| `fracture_model_get_info(model)` | `triangles`, `inside` (how many of them are cut faces), `volume`, `area`, `area_inside`, `closed`, `center` `[x, y, z]`, `bounds` `[x1, y1, z1, x2, y2, z2]` |
| `fracture_model_contains(model, x, y, z)` | is the point inside? |
| `fracture_model_get_neighbours(piece)` | `[index, area, index, area...]`: which pieces of the same break it touches |
| `fracture_model_transform(model, matrix)` | moves, turns, mirrors and scales the model itself |
| `fracture_model_copy(model)`, `fracture_model_exists(model)` | |
| `fracture_model_get_size(model, part)`, `fracture_model_write(model, part, x, y, z, buffer, offset)` | the triangles into a buffer of yours, in `fracture_vertex_format()`. Then call `buffer_set_used_size(buffer, size)`: browsers need it before `vertex_create_buffer_from_buffer` |

## The rest

`fracture_get_version()`, `fracture_is_ready()` (always true, except for a moment in some browsers), `fracture_last_error()`, `fracture_last_error_code()`, `fracture_get_model_count()` (to find forgotten ones), `fracture_shutdown()` (runs by itself at the end of the game).

`FractureError`: `Ok` 0, `InvalidHandle` -1, `InvalidArgument` -2, `OutOfMemory` -3, `BufferTooSmall` -4, `InvalidData` -5.
