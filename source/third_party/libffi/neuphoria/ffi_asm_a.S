/* The architecture's main assembly file, chosen by the compiler's macros. */
#if defined(__aarch64__)
# include "../src/aarch64/sysv.S"
#elif defined(__x86_64__) && defined(_WIN64)
# include "../src/x86/win64.S"
#elif defined(__x86_64__)
# include "../src/x86/unix64.S"
#endif
