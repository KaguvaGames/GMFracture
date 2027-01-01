# GMFracture

Breaks and cuts 3D models while the game runs. Every piece is closed, with new faces inside, and fits its neighbours exactly. Every function starts with `fracture_`.

![A marble temple falls under iron balls](docs/pictures/temple.jpg)

- **Breaks anything closed:** walls, statues, vases, characters without bones. As stone, as glass, as bricks, or around the point that was hit.
- **Cuts along any plane:** where the player draws the line.
- **Fast enough for the moment of the hit:** a model of 9,024 triangles becomes 100 pieces in 30 ms on a Mac mini M1. One cut takes 0.3 ms. It can also work in the background.
- **Knows what still stands:** `FractureLinks` finds the pieces that nothing carries any more, so the top of a column falls and its foot stays.
- **Ready for physics:** each piece gives a convex shape. The demo uses [GMJolt](https://github.com/KaguvaGames/GMJolt).
- **The inside can look different:** its own colour, texture or shader.

```gml
// Create: a model from your vertex buffer, and its pieces
model = fracture_model_from_vbuff(vbuff);
pieces = fracture_model_break(model, { count: 40 });
mesh = new FractureMesh(pieces);

// Draw: each piece with its own matrix
for (var _i = 0; _i < mesh.pieces; _i++)
{
    matrix_set(matrix_world, matrices[_i]);
    mesh.draw_piece(_i, texture);
}
matrix_set(matrix_world, matrix_build_identity());
```

[The guide](docs/GUIDE.md) explains every function, also with a physics engine. [Notes for developers](docs/HANDOFF.md) say how it is built and tested.

| | |
|---|---|
| ![An urn breaks](docs/pictures/urn.jpg) | ![Fruit cut with a sword](docs/pictures/fruit.jpg) |

## When to use it

**A good choice for:**

- Walls, pillars, statues and glass that break where the player hits them, differently each time.
- Cutting games: fruit, wood, robots, along the line that the player draws.
- Making the pieces once in a small tool of yours, and loading them in the game with `fracture_load`.

**Better with something else:**

- One prop that always breaks the same way: the Cell Fracture add-on in Blender makes its pieces, with no extension.
- Characters with bones: it cuts models that stand still. Cut the pose of the moment, or swap the limb.
- 2D sprites: this is for 3D models.
- Holes in walls or tunnels in the ground: it doesn't subtract one model from another. GMVoxel digs.

## Speed

| | 9,024 triangles into 100 pieces | One cut |
|---|---:|---:|
| Mac mini, Apple M1 | 30 ms | 0.3 ms |
| Windows PC, processor of 2017 | 119 to 176 ms | 0.9 to 1.5 ms |
| Linux, in a virtual machine on that PC | 157 to 195 ms | 1.0 to 1.2 ms |
| Edge on that PC | 288 ms | 1.4 ms |

Without the web, it uses up to 8 threads. Large scenes: break while the level loads, and swap the whole model for its pieces at the first hit. The demo's temple is broken into 776 pieces that way.

The demo at 1280 x 720, milliseconds from one picture to the next, the middle value (16.7 is 60 a second, the most that these screens show). GMJolt's physics, shadows and a heavy marble shader are in it:

| | Temple | Sword |
|---|---:|---:|
| Mac mini, Apple M1 | 17.9 to 18.5 | 16.7 |
| Windows PC, Intel HD 630 (built into the processor) | 50 to 81 | 44 to 73 |
| Edge on that PC, fewer pieces | 20 | 43 |

No dedicated graphics card and no real phone was measured yet.

## Results of the tests

The demo tests itself: volumes and closed edges after breaks and cuts, neighbours, files, wrong input, damaged files, work in the background, and the colours of drawn pixels.

| Platform | Checks passed | Failed | Where |
|---|---:|---:|---|
| Windows x64 | 158 | 0 | a real PC (2027-01-01) |
| macOS arm64 | 158 | 0 | a real Mac |
| Linux x64 | 158 | 0 | Ubuntu in a virtual machine (2027-01-01) |
| Android arm64 | 158 | 0 | the emulator |
| iOS | 158 | 0 | the simulator |
| HTML5 | 158 | 0 | Edge, with a graphics card (2027-01-01) |

- **The C++ alone:** 5,214 checks on macOS and Linux, also with the address and undefined behaviour sanitizers. After 400 cuts of each of 6 models, the pieces' volumes add up to the whole within 0.000003%.

**Never tried:** real phones, an Intel Mac, 32-bit and x86 Android, Firefox, Safari and Chrome, dedicated graphics cards, and games compiled with YYC.

## Install

Copy these into your project: the extensions `GMFracture` and `ExtensionCore`, and the scripts `GMFracture_API`, `GMFracture_Tools`, `ExtensionCore_api` and `ExtensionCore_exports`. GameMaker 2024.14.

It adds to a game:

| | |
|---|---|
| Windows | 0.18 MB |
| macOS | 0.52 MB |
| Linux | 0.29 MB |
| Android, for each kind of processor | 0.66 to 0.96 MB |
| HTML5 | 0.09 MB, 0.06 MB as it is sent (gzip) |

## Limits

- **Models must be closed:** every edge with two triangles. `fracture_model_get_info(model).closed` tells. Others can be cut, but may show holes.
- **Models that go through themselves** give wrong faces where they do. Join them in your 3D program first.
- **No physics of its own:** it gives the shapes, a physics engine such as GMJolt moves them.
- **Physics shapes are convex:** a piece with a hollow is filled there. More pieces make them fit better.
- **Each corner keeps its own texture place**, but cut faces are textured from their position in the model.
- In browsers `fracture_model_break_async` stops the game for a moment.

## Other extensions

We found no GameMaker extension that breaks 3D models, in web searches of December 2026. One may exist.

## Demo

[source/GMFracture_gml/GMFracture.yyp](source/GMFracture_gml/GMFracture.yyp)

- **The temple:** click to throw iron balls at marble columns and an urn.
- **The guardian:** a giant statue that bursts, or is cut in two.
- **The stained glass window:** throw balls at it; the coloured light follows each piece that is still there.
- **The castle:** break the wall, then the foot of the tower.
- **The vase:** it breaks, and comes together again with seams of gold.
- **The geode:** it splits, and its pieces break again.
- **The sword:** draw a line, and all the fruit under it is cut.
- **The self-test.**

The models are made in code, except the statue (`guardian.bin`, written by `tools/make_guardian.py`). All materials are drawn by shaders: there are no picture files. The physics is GMJolt, which is in the project.

## Support

GMFracture is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

[LICENSE](LICENSE). GMFracture has no code of others in it. The demo contains Jolt Physics, through GMJolt: [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
