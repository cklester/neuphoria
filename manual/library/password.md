<!-- Made from include/std/password.e by source/make_library.neu: change the comments there -->
# Passwords

```euphoria
include std/password.e
```

Its namespace is `password`.

A program that lets people log in has to check a password, but should not keep it: files get stolen,
and people use one password in many places. These routines make a text that nobody can read the
password from, and that can still check it.

```euphoria
include std/password.e

sequence saved = hash_password("correct horse battery staple")
-- keep saved in your database or file, in place of the password

? check_password("correct horse battery staple", saved)     -- 1
? check_password("correct horse", saved)                    -- 0
```

The method is Argon2id. It is slow on purpose and needs much memory. Nobody notices a hundredth of a
second, but somebody who tries billions of passwords on a stolen file does. The text starts with
`$argon2id$`, and programs in other languages can check it too.

[`random_token`] makes the secret that a browser keeps after someone has logged in.
`demo/net/login.neu` is a small web site with accounts.

## Routines

### hash_password

```euphoria
function hash_password(sequence password)
```

Makes the text to keep in place of a password.

**Parameters:**

- `password`: any text, of any length

**Returns:** A sequence, about 100 letters, digits and signs. It holds all that [`check_password`] needs.

- The same password gives another text every time. So nobody can see which people have the same one.
- Every character counts, also spaces and capitals. Do not trim or change what people type.
- It takes a few hundredths of a second and 19 MiB of memory. A web server does nothing else in that
  time.
- It takes any password, even an empty one. Ask for at least eight characters, or better, more. Rules
  about digits and signs help little.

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

- `password`: what someone typed
- `saved`: the text from [`hash_password`], or any atom if there is no such user

**Returns:** 1 if the password is right, or 0.

With an atom for `saved` you get 0, but it takes as long as for a user who exists. Otherwise the time
would tell who has an account. [`sqlite_value`] fits here, as it gives an atom of your choice if it
finds nothing.

Nothing limits how often somebody can try. A public web site should slow that down.

**Errors:** It is an error if `saved` is another text. Perhaps the password itself was saved.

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

Tells whether a saved text should be made again, because Neuphoria makes stronger ones now.

**Parameters:**

- `saved`: the text that [`hash_password`] made earlier

**Returns:** 1 if it was made with other settings than today's, or with something else, or 0.

Computers get faster, so a later Neuphoria will ask for more work. Only someone who logs in gives you
the password again, so that is the time to do it.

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
[`sqlite_value`]: sqlite.md#sqlite_value
