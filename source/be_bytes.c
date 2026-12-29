/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                    BYTES: CHECKSUMS AND DECOMPRESSION                     */
/*                                                                           */
/*****************************************************************************/
/*
 * hash(x, SHA256), and the runtime's half of include/std/archive.e.
 * Decompression is miniz's (source/third_party/miniz).
 */
#include <stdint.h>
#include <string.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_text.h"
#include "be_value.h"
#include "be_bytes.h"

#include <miniz.h>

/* The bytes of x in *bytes, or 0 if x is not a sequence of whole numbers from 0
   to 255. Free them with EFree() if *owned is set afterwards: those of compact
   text are used where they are. */
int neu_get_bytes(object x, const unsigned char **bytes, size_t *n, int *owned)
{
	s1_ptr s;
	unsigned char *to;
	intptr_t i, c;

	*owned = 0;
	if (!IS_SEQUENCE(x))
		return 0;
	*n = (size_t)SEQ_LEN(x);
	if (is_text(x) && TEXT_WIDTH(SEQ_PTR(x)) == 1) {
		*bytes = TEXT_DATA(SEQ_PTR(x));
		return 1;
	}
	s = SEQ_PTR_U(x);
	to = (unsigned char *)EMalloc(*n + 1);
	for (i = 0; i < (intptr_t)*n; i++) {
		if (!int_value(s->base[i + 1], &c) || c < 0 || c > 255) {
			EFree((char *)to);
			return 0;
		}
		to[i] = (unsigned char)c;
	}
	*bytes = to;
	*owned = 1;
	return 1;
}

/* A sequence of these bytes */
object neu_from_bytes(const unsigned char *bytes, size_t n)
{
	s1_ptr s = NewS1((intptr_t)n);
	size_t i;

	for (i = 0; i < n; i++)
		s->base[i + 1] = bytes[i];
	return MAKE_SEQ(s);
}

/***********/
/* SHA-256 */
/***********/

/* As in FIPS 180-4 */
static const uint32_t K[64] = {
	0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
	0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
	0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
	0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
	0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
	0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
	0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
	0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
};

#define ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))

static void sha256_blocks(uint32_t h[8], const unsigned char *p, size_t blocks)
{
	uint32_t w[64], v[8], t1, t2;
	int i;
	for (; blocks > 0; blocks--, p += 64) {
		for (i = 0; i < 16; i++)
			w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16
				| (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
		for (; i < 64; i++)
			w[i] = w[i - 16] + w[i - 7]
				+ (ROR(w[i - 15], 7) ^ ROR(w[i - 15], 18) ^ (w[i - 15] >> 3))
				+ (ROR(w[i - 2], 17) ^ ROR(w[i - 2], 19) ^ (w[i - 2] >> 10));
		memcpy(v, h, sizeof(v));
		for (i = 0; i < 64; i++) {
			t1 = v[7] + (ROR(v[4], 6) ^ ROR(v[4], 11) ^ ROR(v[4], 25))
				+ ((v[4] & v[5]) ^ (~v[4] & v[6])) + K[i] + w[i];
			t2 = (ROR(v[0], 2) ^ ROR(v[0], 13) ^ ROR(v[0], 22))
				+ ((v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]));
			memmove(v + 1, v, 7 * sizeof(v[0]));
			v[4] += t1;
			v[0] = t1 + t2;
		}
		for (i = 0; i < 8; i++)
			h[i] += v[i];
	}
}

/* hash(x, SHA256): eight numbers of 32 bits */
object neu_sha256(object x)
{
	uint32_t h[8] = {
		0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
	};
	unsigned char last[128];
	const unsigned char *bytes;
	size_t n, rest, padded;
	uint64_t bits;
	int i, owned;
	s1_ptr result;

	if (!neu_get_bytes(x, &bytes, &n, &owned))
		RTFatal("hash(x, SHA256) needs a sequence of bytes, 0 to 255");
	sha256_blocks(h, bytes, n / 64);
	rest = n % 64;
	memset(last, 0, sizeof(last));
	memcpy(last, bytes + n - rest, rest);
	last[rest] = 0x80;
	padded = rest < 56 ? 64 : 128;
	bits = (uint64_t)n * 8;
	for (i = 1; i <= 8; i++, bits >>= 8)
		last[padded - i] = (unsigned char)bits;
	sha256_blocks(h, last, padded / 64);
	if (owned)
		EFree((char *)bytes);

	result = NewS1(8);
	for (i = 0; i < 8; i++)
		result->base[i + 1] = make_atom32(h[i]);
	return MAKE_SEQ(result);
}

/*****************/
/* Decompression */
/*****************/

/* machine_func(M_INFLATE, {bytes, start, most}): undoes "deflate", the
   compression in zip and gzip files, from the element start on. The result is
   {data, used}, where used is how many bytes the compressed data took, or a
   negative number: -1 if it is damaged, -2 if it is not complete, -3 if data
   would be longer than most. */
object neu_inflate(object x)
{
	s1_ptr s, result;
	const unsigned char *bytes;
	unsigned char *out;
	size_t n, used = 0, have = 0, size, in, space;
	intptr_t start, most;
	int owned;
	tinfl_decompressor *state;
	tinfl_status status;
	object data;

	if (!IS_SEQUENCE(x) || (s = SEQ_PTR_U(x))->length != 3
			|| !int_value(s->base[2], &start) || !int_value(s->base[3], &most)
			|| !neu_get_bytes(s->base[1], &bytes, &n, &owned))
		RTFatal("decompression needs a sequence of bytes, 0 to 255, a place in it and a size");
	if (start < 1 || (size_t)start > n + 1 || most < 0) {
		if (owned)
			EFree((char *)bytes);
		return -2;
	}
	start--;

	/* One byte more than allowed tells data of just that size from longer data */
	size = (n - start) * 4 + 1024;
	if (size > (size_t)most + 1)
		size = (size_t)most + 1;
	out = (unsigned char *)EMalloc(size);
	state = (tinfl_decompressor *)EMalloc(sizeof(tinfl_decompressor));
	tinfl_init(state);
	for (;;) {
		in = n - start - used;
		space = size - have;
		status = tinfl_decompress(state, bytes + start + used, &in, out, out + have, &space,
			TINFL_FLAG_USING_NON_WRAPPING_OUTPUT_BUF);
		used += in;
		have += space;
		if (status != TINFL_STATUS_HAS_MORE_OUTPUT || size > (size_t)most)
			break;
		size = size > ((size_t)most + 1) / 2 ? (size_t)most + 1 : size * 2;
		out = (unsigned char *)ERealloc((char *)out, size);
	}
	EFree((char *)state);
	if (owned)
		EFree((char *)bytes);

	if (have > (size_t)most || status != TINFL_STATUS_DONE) {
		EFree((char *)out);
		return have > (size_t)most || status == TINFL_STATUS_HAS_MORE_OUTPUT ? -3
			: status == TINFL_STATUS_FAILED_CANNOT_MAKE_PROGRESS
				|| status == TINFL_STATUS_NEEDS_MORE_INPUT ? -2 : -1;
	}
	if (have > 0 && text_results)
		data = text_from_bytes(out, (intptr_t)have);
	else {
		s1_ptr list = NewS1((intptr_t)have);
		size_t i;
		for (i = 0; i < have; i++)
			list->base[i + 1] = out[i];
		data = MAKE_SEQ(list);
	}
	EFree((char *)out);
	result = NewS1(2);
	result->base[1] = data;
	result->base[2] = (object)used;
	return MAKE_SEQ(result);
}

/* machine_func(M_CRC32, bytes): the check that zip and gzip files use */
object neu_crc32(object x)
{
	static uint32_t table[256];
	const unsigned char *bytes;
	size_t i, n;
	uint32_t c;
	int owned, k;

	if (!neu_get_bytes(x, &bytes, &n, &owned))
		RTFatal("a checksum needs a sequence of bytes, 0 to 255");
	if (table[1] == 0) {
		for (i = 0; i < 256; i++) {
			c = (uint32_t)i;
			for (k = 0; k < 8; k++)
				c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
			table[i] = c;
		}
	}
	c = 0xFFFFFFFFu;
	for (i = 0; i < n; i++)
		c = table[(c ^ bytes[i]) & 255] ^ (c >> 8);
	if (owned)
		EFree((char *)bytes);
	return make_atom32(~c);
}
