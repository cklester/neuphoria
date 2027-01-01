<!-- Made from include/std/sqlcommon.e by source/make_library.neu: change the comments there -->
# Values of SQL databases

```euphoria
include std/sqlcommon.e
```

Its namespace is `sqlcommon`.

These constants are the same for [SQLite databases] and
[PostgreSQL databases]. Those files include this one.

**Values:**

| Name | Meaning |
| --- | --- |
| `SQL_ERROR` | The first element of an error value, `{SQL_ERROR, code, message}` |
| `SQL_BLOB` | The first element of a blob, `{SQL_BLOB, bytes}` |
| `SQL_LIST` | The first element of a list for PostgreSQL, `{SQL_LIST, elements}` |
| `SQL_NULL` | The value NULL |

What a row looks like:

| Name | Meaning |
| --- | --- |
| `SQL_ROWS` | A sequence of the values, in the order of the columns |
| `SQL_MAPS` | A map from the names of the columns to the values |

[PostgreSQL databases]: postgres.md#postgresql-databases
[SQLite databases]: sqlite.md#sqlite-databases
