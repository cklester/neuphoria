/* x86-64 Unix also assembles the Win64 ABI code; empty elsewhere. */
#if defined(__x86_64__) && !defined(_WIN64)
# include "../src/x86/win64.S"
#endif
