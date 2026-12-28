/* The architecture's main C file, chosen by the compiler's macros, so one
   makefile rule builds libffi for every target. */
#if defined(__aarch64__)
# include "../src/aarch64/ffi.c"
#elif defined(__x86_64__) && defined(_WIN64)
# include "../src/x86/ffiw64.c"
#elif defined(__x86_64__)
# include "../src/x86/ffi64.c"
#elif defined(__EMSCRIPTEN__)
# include "../src/wasm/ffi.c"
#endif
