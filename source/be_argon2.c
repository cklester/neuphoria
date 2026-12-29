/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                            ARGON2, FOR PASSWORDS                          */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/password.e. The work is Monocypher's
 * (source/third_party/monocypher).
 *
 * This is a file of its own, and for machine_func(M_ARGON2, x) neuc writes a call to
 * neu_argon2() (see opMACHINE_FUNC in compile.e), so that only a program that uses
 * std/password.e has all this in it.
 */
#include <stdint.h>
#include <stdlib.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_bytes.h"
#include "be_value.h"
#include "be_secret.h"

#include <monocypher.h>

/* machine_func(M_ARGON2, {password, salt, memory, passes, lanes, size}): Argon2id,
   version 1.3. The memory is in units of 1024 bytes. The result is a sequence of
   size bytes, 0 if the numbers are not ones that Argon2 takes, or -1 if there is
   not enough memory. */
object neu_argon2(object x)
{
	crypto_argon2_config config;
	crypto_argon2_inputs inputs;
	const unsigned char *password, *salt;
	size_t password_size, salt_size;
	int own_password, own_salt, i;
	intptr_t number[4];
	unsigned char hash[64];
	void *work;
	object result;
	s1_ptr s;

	if (!IS_SEQUENCE(x) || SEQ_LEN(x) != 6)
		RTFatal("Argon2 needs six values");
	s = SEQ_PTR_U(x);
	for (i = 0; i < 4; i++)
		if (!int_value(s->base[i + 3], &number[i]) || number[i] < 1 || number[i] > INT32_MAX)
			return ATOM_0;
	if (number[2] > 255 || number[0] < 8 * number[2] || number[3] < 4 || number[3] > (intptr_t)sizeof hash
			|| (uint64_t)number[0] * 1024 > SIZE_MAX / 2)
		return ATOM_0;
	if (!neu_get_bytes(s->base[1], &password, &password_size, &own_password))
		RTFatal("a password needs to be a sequence of bytes, 0 to 255");
	if (!neu_get_bytes(s->base[2], &salt, &salt_size, &own_salt))
		RTFatal("a salt needs to be a sequence of bytes, 0 to 255");

	if (salt_size < 8 || salt_size > INT32_MAX || password_size > INT32_MAX) {
		result = ATOM_0;
	}
	else if ((work = malloc((size_t)number[0] * 1024)) == NULL) {
		result = ATOM_M1;
	}
	else {
		config.algorithm = CRYPTO_ARGON2_ID;
		config.nb_blocks = (uint32_t)number[0];
		config.nb_passes = (uint32_t)number[1];
		config.nb_lanes = (uint32_t)number[2];
		inputs.pass = password;
		inputs.pass_size = (uint32_t)password_size;
		inputs.salt = salt;
		inputs.salt_size = (uint32_t)salt_size;
		crypto_argon2(hash, (uint32_t)number[3], work, config, inputs, crypto_argon2_no_extras);
		free(work); /* crypto_argon2() has wiped it */
		result = neu_from_bytes(hash, (size_t)number[3]);
		crypto_wipe(hash, sizeof hash);
	}
	if (own_password) {
		crypto_wipe((void *)password, password_size);
		EFree((char *)password);
	}
	if (own_salt)
		EFree((char *)salt);
	return result;
}
