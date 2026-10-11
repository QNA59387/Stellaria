# STELLARIA v22 Phase 6

- Dense player/hostile projectile motion uses C-contiguous NumPy `float32` arrays above 48 objects.
- Enemy broad-phase collision uses a reusable 128 px spatial hash before precise circle tests.
- Combo timing is routed through `native_accel`; the included Python fallback works immediately.
- `native_accel.pyx` and `setup_native.py` allow an optional CPython 3.12 Windows `.pyd` build.
- The bundled Windows runtime includes NumPy 2.3.5, so `start.bat` enables vectorization without setup.

The optional Cython extension is not precompiled because a Windows CPython 3.12 ABI-compatible
compiler is not available in the Linux build environment. Gameplay does not depend on it.
