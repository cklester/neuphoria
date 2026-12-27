# libffi in Neuphoria

Neuphoria's foreign function interface on 64-bit targets (`source/be_ffi.c`)
calls C, and makes call-backs, through [libffi](https://github.com/libffi/libffi).
This folder vendors **libffi 3.8.3** (released 2026-12-04, MIT licence: see
`../LICENSE`) and builds it with `zig cc`, without libffi's configure script.

## What is here

- `../src`, `../include`: unchanged files from the libffi 3.8.3 release
  tarball, only those the five targets below need.
- `ffi.h`: `include/ffi.h.in` with configure's substitutions made by hand. The
  target (`X86_64`, `X86_WIN64` or `AARCH64`) is chosen from the compiler's
  own macros, so one header serves every target.
- `fficonfig.h`: configure's answers for these targets, written once.
- `ffitarget.h`: includes the architecture's `ffitarget.h`.
- `ffi_arch_*.c`, `ffi_asm_*.S`: include the architecture's C and assembly
  files, so one makefile rule builds libffi for any target.

## Targets

| Target | libffi target | Closures |
| --- | --- | --- |
| x86_64-linux | X86_64 | mmap |
| aarch64-linux | AARCH64 | mmap |
| x86_64-macos | X86_64 | mmap (`FFI_MMAP_EXEC_WRIT`) |
| aarch64-macos | AARCH64 | trampoline table |
| x86_64-windows-gnu | X86_WIN64 | VirtualAlloc |

Static trampolines (`FFI_EXEC_STATIC_TRAMP`) are off, as with
`--disable-exec-static-tramp`. Neuphoria builds for these 64-bit targets
only; the hand-written `be_callc.c` that served 32-bit ones is gone.

`ffi_arch_a.c` also builds libffi's WebAssembly file (`../src/wasm`, from the
v3.8.3 tag) under Emscripten, with pointers of 64 or 32 bits. Only `neuc -web`
(`source/web`) uses it.

## Updating libffi

1. Download the release tarball from the libffi GitHub releases page.
2. Copy over the same files in `../src` and `../include` (`ls -R ..` lists them).
3. Diff the new `include/ffi.h.in` against the old one, and apply the changes
   to `ffi.h`, keeping the target block at the top and the `NEU_FFI_*` names
   in place of `@HAVE_LONG_DOUBLE@` and `@FFI_EXEC_TRAMPOLINE_TABLE@`. Update
   the version strings.
4. Diff `fficonfig.h.in` and `configure.host` for new settings these targets
   need.
5. Build on all five CI targets and run `tests/t_ffi.e`.
