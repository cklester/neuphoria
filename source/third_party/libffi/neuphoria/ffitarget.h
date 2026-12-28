/* Picks the architecture's ffitarget.h, which libffi's configure would
   have linked into the include folder. */
#if defined(__aarch64__)
# include "../src/aarch64/ffitarget.h"
#elif defined(__x86_64__)
# include "../src/x86/ffitarget.h"
#elif defined(__EMSCRIPTEN__)
# include "../src/wasm/ffitarget.h"
#else
# error "Neuphoria's libffi build supports x86-64, arm64 and WebAssembly only"
#endif
