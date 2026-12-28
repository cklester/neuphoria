/* fficonfig.h for Neuphoria's build of libffi 3.8.3.

   libffi normally generates this file with its configure script. Neuphoria
   builds libffi with zig cc for a fixed set of targets, so the answers are
   written here once, chosen by the compiler's own macros:

     x86_64-linux, aarch64-linux   (glibc or musl)
     x86_64-macos, aarch64-macos
     x86_64-windows-gnu            (MinGW ABI, which zig cc targets)

   Static trampolines (FFI_EXEC_STATIC_TRAMP) are left off everywhere, as
   --disable-exec-static-tramp would; closures then use libffi's mmap path,
   or the trampoline table on Apple arm64. */

#ifndef NEU_FFICONFIG_H
#define NEU_FFICONFIG_H

#if !defined(__x86_64__) && !defined(__aarch64__) && !defined(__EMSCRIPTEN__)
# error "Neuphoria's libffi build supports x86-64, arm64 and WebAssembly only"
#endif

#define PACKAGE "libffi"
#define PACKAGE_NAME "libffi"
#define PACKAGE_TARNAME "libffi"
#define PACKAGE_VERSION "3.8.3"
#define PACKAGE_STRING "libffi 3.8.3"
#define PACKAGE_BUGREPORT "http://github.com/libffi/libffi/issues"
#define PACKAGE_URL ""
#define VERSION "3.8.3"

#define STDC_HEADERS 1
#define HAVE_MEMCPY 1
#define HAVE_INTTYPES_H 1
#define HAVE_STDINT_H 1
#define HAVE_STDIO_H 1
#define HAVE_STDLIB_H 1
#define HAVE_STRING_H 1
#define HAVE_STRINGS_H 1
#define HAVE_SYS_STAT_H 1
#define HAVE_SYS_TYPES_H 1
#define HAVE_UNISTD_H 1

#define SIZEOF_DOUBLE 8
#if defined(__EMSCRIPTEN__) && !defined(__wasm64__)
# define SIZEOF_SIZE_T 4
#else
# define SIZEOF_SIZE_T 8
#endif

#if defined(__APPLE__) && defined(__aarch64__)
# define SIZEOF_LONG_DOUBLE 8
#else
  /* x87 80-bit on x86-64 (MinGW included), IEEE quad on arm64 Linux */
# define HAVE_LONG_DOUBLE 1
# define SIZEOF_LONG_DOUBLE 16
#endif

#ifndef _WIN32
# define HAVE_ALLOCA_H 1
# define HAVE_DLFCN_H 1
# define HAVE_HIDDEN_VISIBILITY_ATTRIBUTE 1
#endif

#if defined(__x86_64__) && !defined(_WIN32)
# define HAVE_AS_X86_PCREL 1
#endif

/* unix64.S writes its own unwind tables; on Linux the CFI directives match
   what configure finds with gcc or clang. Apple's x86-64 asm path and the
   Windows path (SEH) do not use them. */
#if defined(__linux__) || (defined(__APPLE__) && defined(__aarch64__))
# define HAVE_AS_CFI_PSEUDO_OP 1
#endif

#define EH_FRAME_FLAGS "a"

#ifdef __APPLE__
# define SYMBOL_UNDERSCORE 1
# ifdef __aarch64__
#  define FFI_EXEC_TRAMPOLINE_TABLE 1
# else
#  define FFI_MMAP_EXEC_WRIT 1
# endif
#endif

#ifdef HAVE_HIDDEN_VISIBILITY_ATTRIBUTE
#ifdef LIBFFI_ASM
#ifdef __APPLE__
#define FFI_HIDDEN(name) .private_extern name
#else
#define FFI_HIDDEN(name) .hidden name
#endif
#else
#define FFI_HIDDEN __attribute__ ((visibility ("hidden")))
#endif
#else
#ifdef LIBFFI_ASM
#define FFI_HIDDEN(name)
#else
#define FFI_HIDDEN
#endif
#endif

#endif /* NEU_FFICONFIG_H */
