# GMFracture: notes for developers

## How it works

- `source/spec.gmidl` is the list of functions; extgen makes `code_gen/` and `GMFracture_API` from it (`tools/mac/extgen.sh`). Never edit those by hand.
- `src/core/solid.cpp`: cutting, breaking, neighbours, hulls. `file.cpp`: saving. No GameMaker in there: `tests/run.sh` tests it alone.
- `src/native/GMFracture_native.cpp`: handles, one thread for work in the background, the functions of the spec.
- `GMFracture_Tools`: everything a game normally calls.

**Models** are lists of triangles without shared corners. Two corners are the same point when their three floats have the same bits. So a cut must give the same bits for both triangles of an edge: `crossing` always computes an edge from the same end.

**A cut** (`cut`) keeps the triangles on one side, splits those on the plane, chains the new edges into loops, joins holes to their outline with a bridge, and fills them by clipping ears. When no clean ear is left (slivers, rounding), it takes the one that does the least harm.

**A break** (`shatter`) puts points into the model and cuts out the room that is closest to each (Voronoi), on up to 8 threads. `tidy` then fills each cut face again from its outline: about 60% fewer triangles.

## Building and testing

| | |
|---|---|
| Windows | `tools/windows/fr_all.sh` (copies to the Windows PC, builds, runs the self-test there) |
| macOS | `tools/mac/sync_to_mac.sh`, then on the Mac `tools/mac/fr_run_mac.sh` |
| Linux | `tools/linux/sync.sh`, then on the machine `tools/linux/fr_build.sh` |
| Android | `tools/windows/fr_android.ps1`, `fr_apk.ps1 -Autotest` |
| iOS | on the Mac `AUTOTEST=1 tools/mac/fr_ios_build.sh`, `fr_ios_sim.sh` |
| HTML5 | `tools/web/build_wasm.sh`, `tools/web/run_web.sh` |
| The C++ alone | `tests/run.sh [files to read]`, `SAN=1` with sanitizers |

`tools/gen_demo_yy.py` writes the demo's resource files. `GMFRACTURE_SHOW=<name>` (temple, sword, throw, burst, cut, window, castle, geode or vase) makes the pictures of a film, 60 a second for `GMFRACTURE_SECONDS`, into the folder `fracture_show`; on the Mac `tools/mac/fr_show_mac.sh temple`. `tools/make_guardian.py` makes the statue (`guardian.bin`).

## Traps

- **GameMaker's Mac runner replaces C++'s `new` for the whole program, with one lock around it.** Eight threads that ask for memory wait for each other: 100 pieces took 1,067 ms, and 30 ms after the core got memory straight from `malloc` (`Own`, `List`, `Map` in `solid.h`). Don't use plain `std::vector` in the core.
- **Direct3D computes both sides of an `if` in a shader:** the shadow maps have a shader of their own.
- Give pieces round centres (`FractureMesh` does it): otherwise rounding opens hairline gaps between pieces that haven't moved.
- GMJolt's vectors are structs (`.x`, `.y`, `.z`), not arrays.
- On iOS built from the Mac itself, Igor doesn't unzip the frameworks: `fr_ios_build.sh` does, GMJolt's too.
- iOS simulators and headless browsers draw with the processor. The self-test measures a tiny picture first and stays small there.
