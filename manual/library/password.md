<!-- Made from include/std/password.e by source/make_library.neu: change the comments there -->
# Passwords

```euphoria
include std/password.e
```

Its namespace is `password`.

A program that lets people log in has to know whether a password is right, but
should not keep the password itself: files get copied and stolen, and people use
one password in many places. These routines make a text from which nobody can
read the password, and with which it can still be checked.

```euphoria
include std/password.e

sequence saved = hash_password("correct horse battery staple")
-- keep saved in your database or file, in place of the password

? check_password("correct horse battery staple", saved)  -- 1
? check_password("correct horse", saved)                 -- 0
```

The method is Argon2id, which is slow on purpose and needs much memory: a visitor
does not notice a few hundredths of a second, but someone who tries billions of
passwords on a stolen file does. The text is in the usual form, which starts with
`$argon2id$`, so programs in other languages can check it too.

For the secret that a browser keeps after someone has logged in, see
[`random_token`]. `demo/net/login.neu` is a small web site with accounts.

## Routines

### hash_password

```euphoria
function hash_password(sequence password)
```

Makes the text to keep in place of a password.

**Parameters:**

- `password`: a sequence of characters. Any will do, and any number of them.

**Returns:** A sequence, about 100 letters, digits and signs. It holds all that
[`check_password`] needs.

- The same password gives another text every time, so nobody can see which people
  have the same one.
- Every character counts, spaces and capitals too.
- It takes a few hundredths of a second, and 19 MiB of memory meanwhile. A web
  server does nothing else in that time.
- Whether a password is good enough is for your program to say: ask for at least
  eight characters, or better, more. Rules about digits and signs help little.

**Example:**

```euphoria
sqlite_exec(db, "insert into users (name, password) values (?, ?)",
    {name, hash_password(password)})
```

**See also:** [`check_password`], [`needs_rehash`], [`random_token`]

### check_password

```euphoria
function check_password(sequence password, object saved)
```

Tells whether a password is the right one.

**Parameters:**

- `password`: a sequence of characters, what someone typed
- `saved`: an object, the text that [`hash_password`] made, or any atom if
  there is no such user

**Returns:** An integer, 1 if the password is right, or 0

- With an atom for `saved` the answer is 0, but it takes as long as for a user
  who exists. Otherwise anyone could find out who has an account, from how quickly
  your program says no. This is why `sqlite_value()` fits here so well: it gives
  an atom of your choice when nothing is found.
- A text that did not come from Argon2id is an error, as it means that something
  else, perhaps the password itself, was saved.
- It limits nothing. A public web site should also slow down someone who keeps
  trying.

**Example:**

```euphoria
object saved = sqlite_value(db, "select password from users where name = ?", {name}, 0)
if check_password(password, saved) then
    -- log in
end if
```

**See also:** [`hash_password`], [`needs_rehash`]

### needs_rehash

```euphoria
function needs_rehash(sequence saved)
```

Tells whether a saved text should be made again, since Neuphoria now makes stronger
ones.

**Parameters:**

- `saved`: a sequence, the text that [`hash_password`] made earlier

**Returns:** An integer, 1 if it was made with other settings than today's, or with something
else than [`hash_password`], or 0

Computers get faster, so a later Neuphoria will ask for more work. Only someone
who logs in gives you the password to make a new text from, so that is the time
to do it.

**Example:**

```euphoria
if check_password(password, saved) then
    if needs_rehash(saved) then
        sqlite_exec(db, "update users set password = ? where name = ?",
            {hash_password(password), name})
    end if
end if
```

**See also:** [`hash_password`], [`check_password`]

[`check_password`]: #check_password
[`hash_password`]: #hash_password
[`needs_rehash`]: #needs_rehash
[`random_token`]: rand.md#random_token
