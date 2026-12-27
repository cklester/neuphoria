--****
-- == Values of SQL Databases
--
-- <<LEVELTOC level=2 depth=4>>
--
-- These constants are the same for [[:SQLite Databases]] and
-- [[:PostgreSQL Databases]]. Those files include this one.

namespace sqlcommon

--****
-- Values:

public constant
	--** the first element of an error value, ##{SQL_ERROR, code, message}##
	SQL_ERROR = -6,
	--** the first element of a blob, ##{SQL_BLOB, bytes}##
	SQL_BLOB = -7,
	--** the first element of a list for PostgreSQL, ##{SQL_LIST, elements}##
	SQL_LIST = -8,
	--** the value NULL
	SQL_NULL = {-3}

--****
-- What a row looks like:

public constant
	--** a sequence of the values, in the order of the columns
	SQL_ROWS = 0,
	--** a map from the names of the columns to the values
	SQL_MAPS = 1
