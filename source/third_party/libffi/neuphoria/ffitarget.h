/* Picks the architecture's ffitarget.h, which libffi's configure would
   have linked into the include folder. */
#if defined(__aarch64__)
# include "../src/aarch64/ffitarget.h"
#elif defined(__x86_64__)
# include "../src/x86/ffitarget.h"
#else
# error "Neuphoria's libffi build supports x86-64 and arm64 only"
#endif
