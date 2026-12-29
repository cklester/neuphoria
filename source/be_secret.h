#ifndef BE_SECRET_H_
#define BE_SECRET_H_

/* be_secret.c: random_bytes() of std/rand.e */
object neu_random_bytes(object x);

/* be_argon2.c: std/password.e */
object neu_argon2(object x);

#endif
