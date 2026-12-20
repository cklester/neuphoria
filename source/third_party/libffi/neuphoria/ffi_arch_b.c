/* x86-64 Unix also builds the Win64 ABI code (for FFI_WIN64 calls);
   on other targets this file is empty. */
#if defined(__x86_64__) && !defined(_WIN64)
# include "../src/x86/ffiw64.c"
#else
typedef int neu_ffi_arch_b_empty;
#endif
