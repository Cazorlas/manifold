# Paper fork

The `paper` branch adds a Windows x64 build of Manifold's C API for the Paper
Revit add-in. It links the geometry core into a single `manifoldc.dll`.

From the repository root, run in Windows PowerShell 5.1:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build-paper.ps1
```

Requires Visual Studio 18 Community at its default location, with the x64 C++
tools, Windows SDK and bundled CMake. The script imports `vcvars64.bat`, uses
bundled Ninja when available (otherwise NMake), and builds Release with at most
two jobs. Downloads, parallel backend, tests and Python bindings are disabled.

Ship only `build-paper/out/win-x64/manifoldc.dll` next to the .NET assembly.
The core and CRT are static (`/MT` / `MultiThreaded`): Revit already loads its
own `msvcp140`, so this DLL must not require a newer Visual C++ runtime or a
separate `manifold.dll`. Windows system DLLs remain runtime dependencies.

The generated CMake wrapper keeps `BUILD_SHARED_LIBS=ON` in the cache while
selecting static libraries in its directory scope; `MANIFOLD_PAPER_SHARED_CAPI`
explicitly makes only the C API shared. Other builds retain their defaults.

Use the existing C export `void manifold_version(int version[3])` to verify
the loaded library version. Pass storage for three 32-bit integers; this source
reports `{3, 5, 1}`. The declaration is in
`bindings/c/include/manifold/manifoldc.h`.
