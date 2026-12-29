#ifndef BE_BYTES_H_
#define BE_BYTES_H_

/* be_bytes.c: std/hash.e's SHA256, and std/archive.e */
object neu_sha256(object x);
object neu_inflate(object x);
object neu_crc32(object x);

/* Between sequences and bytes */
int neu_get_bytes(object x, const unsigned char **bytes, size_t *n, int *owned);
object neu_from_bytes(const unsigned char *bytes, size_t n);

#endif
