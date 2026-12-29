# Monocypher in Neuphoria

`include/std/password.e` hashes passwords with Argon2id, from
[Monocypher](https://monocypher.org) (`source/be_argon2.c` calls it). This folder
vendors **Monocypher 4.0.3**, which is in the public domain (CC-0) or under the
2-clause BSD licence, as you choose: see `../LICENSE`. It is built with `zig cc`
into the interpreter, the backend and `eu.a`, on every target.

## What is here

- `../src/monocypher.c`, `../src/monocypher.h`: unchanged from the 4.0.3 release.
- `../LICENSE`: Monocypher's `LICENCE.md`.

Only `crypto_argon2()` and `crypto_wipe()` are called. A program that `neuc` makes
has Monocypher in it only if it uses `std/password.e`: see `source/be_argon2.c`.

The random numbers of `random_bytes()` do not come from here, but from the
operating system.

## Updating Monocypher

1. Download `monocypher-VERSION.tar.gz` from its GitHub releases, and compare its
   SHA-512 with the one on https://monocypher.org/download/.
2. Copy `src/monocypher.c`, `src/monocypher.h` and `LICENCE.md` over the ones here.
3. Update the version above.
4. Build on all five CI targets and run `tests/t_password.e`.
