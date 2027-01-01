--****
-- # Values of SQL databases
--
-- These constants are the same for [SQLite databases] and
-- [PostgreSQL databases]. Those files include this one.

namespace sqlcommon

--****
-- Values:

public constant
	--** The first element of an error value, `{SQL_ERROR, code, message}`
	SQL_ERROR = -6,
	--** The first element of a blob, `{SQL_BLOB, bytes}`
	SQL_BLOB = -7,
	--** The first element of a list for PostgreSQL, `{SQL_LIST, elements}`
	SQL_LIST = -8,
	--** The value NULL
	SQL_NULL = {-3}

--****
-- What a row looks like:

public constant
	--** A sequence of the values, in the order of the columns
	SQL_ROWS = 0,
	--** A map from the names of the columns to the values
	SQL_MAPS = 1
