/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                         RANDOM BYTES NOBODY CAN GUESS                     */
/*                                                                           */
/*****************************************************************************/
/*
 * random_bytes() of include/std/rand.e: the operating system's own random numbers.
 */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#  include <windows.h>
#elif defined(__linux__)
#  include <errno.h>
#  include <fcntl.h>
#  include <unistd.h>
#  include <sys/syscall.h>
#elif defined(__EMSCRIPTEN__)
#  include <unistd.h>
#endif

#include "alldefs.h"
#include "be_alloc.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_bytes.h"
#include "be_value.h"
#include "be_secret.h"

/* Fill to[0..n-1] with random bytes nobody can guess. Returns 0 if the system
   has none to give: there is no second best to fall back on. */
static int fill_random(unsigned char *to, size_t n)
{
#ifdef _WIN32
	/* BCryptGenRandom() is loaded here, so that programs need no other library */
	typedef LONG (WINAPI *generator)(void *, unsigned char *, ULONG, ULONG);
	static generator generate = NULL;
	const ULONG SYSTEM_PREFERRED = 2;

	if (generate == NULL) {
		HMODULE lib = LoadLibraryExW(L"bcrypt.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
		if (lib == NULL)
			return 0;
		generate = (generator)(void *)GetProcAddress(lib, "BCryptGenRandom");
		if (generate == NULL)
			return 0;
	}
	while (n > 0) {
		ULONG part = n > 0x10000000 ? 0x10000000 : (ULONG)n;
		if (generate(NULL, to, part, SYSTEM_PREFERRED) < 0)
			return 0;
		to += part;
		n -= part;
	}
	return 1;
#elif defined(__linux__)
	/* the system call itself: older C libraries have no getrandom() */
	while (n > 0) {
		long got = syscall(SYS_getrandom, to, n > 0x1000000 ? 0x1000000 : n, 0);
		if (got < 0) {
			if (errno == EINTR)
				continue;
			break;
		}
		to += got;
		n -= (size_t)got;
	}
	if (n > 0) {
		/* a kernel from before 2014, or a sandbox that forbids the call */
		int f = open("/dev/urandom", O_RDONLY | O_CLOEXEC);
		if (f < 0)
			return 0;
		while (n > 0) {
			ssize_t got = read(f, to, n);
			if (got < 0 && errno == EINTR)
				continue;
			if (got <= 0)
				break;
			to += got;
			n -= (size_t)got;
		}
		close(f);
	}
	return n == 0;
#elif defined(__EMSCRIPTEN__)
	while (n > 0) {
		size_t part = n > 256 ? 256 : n;
		if (getentropy(to, part) != 0)
			return 0;
		to += part;
		n -= part;
	}
	return 1;
#else
	/* macOS and the BSDs: it cannot fail */
	arc4random_buf(to, n);
	return 1;
#endif
}

/* Overwrite a secret, in a way that the compiler does not leave out */
static void wipe(unsigned char *bytes, size_t n)
{
	volatile unsigned char *p = bytes;

	while (n-- > 0)
		*p++ = 0;
}

/* machine_func(M_RANDOM_BYTES, n) */
object neu_random_bytes(object x)
{
	const intptr_t MOST = 0x10000000;
	unsigned char few[64], *bytes = few;
	intptr_t n;
	object result;

	if (!int_value(x, &n) || n < 0 || n > MOST)
		RTFatal("random_bytes() needs a whole number of bytes, from 0 to %d", (int)MOST);
	if (n > (intptr_t)sizeof few)
		bytes = (unsigned char *)EMalloc(n);
	if (!fill_random(bytes, (size_t)n))
		RTFatal("the system has no safe random numbers to give");
	result = neu_from_bytes(bytes, (size_t)n);
	wipe(bytes, (size_t)n);
	if (bytes != few)
		EFree((char *)bytes);
	return result;
}
