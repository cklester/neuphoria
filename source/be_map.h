#ifndef BE_MAP_H_
#define BE_MAP_H_

#include "execute.h"

/* The map engine: see be_map.c. */

struct map_row {
	object key;                 /* NOVALUE if this row's entry was removed */
	object value;
};

struct map {
	struct map_row *rows;       /* the entries, in the order they were added */
#if defined(EUDOUBLE_LONG)
	cleanup_ptr cleanup;
	intptr_t ref;
#else
	/* ref must be at the same offset as in struct s1 and struct d */
	intptr_t ref;               /* reference count */
	cleanup_ptr cleanup;        /* custom clean up when the map is deallocated */
#endif
	intptr_t length;            /* number of entries */
	uint64_t *index;            /* hash table of the rows, or NULL if there are few */
	uint32_t mask;              /* slots in index, less 1 */
	uint32_t used;              /* rows in use, counting removed entries */
	uint32_t capacity;          /* rows allocated */
};
typedef struct map *map_ptr;

_Static_assert(offsetof(struct map, ref) == offsetof(struct s1, ref),
	"struct map and struct s1 must keep ref at the same offset");
_Static_assert(offsetof(struct map, cleanup) == offsetof(struct s1, cleanup),
	"struct map and struct s1 must keep cleanup at the same offset");

/* Make an empty map with one reference and room for size entries. */
map_ptr neu_map_new(intptr_t size);

/* Drop one reference, and free the map if it was the last. */
void neu_map_release(map_ptr m);

/* Where key's value is, or NULL if key is not in the map. It holds until the
   map is next changed. */
object_ptr neu_map_find(map_ptr m, object key);

/* These two change *mp. If the map has other references, they first replace *mp
   with a copy, so nobody else sees the change. key is only borrowed. */

/* Set key's value. The map takes over the caller's reference to value. */
void neu_map_put(map_ptr *mp, object key, object value);

/* Remove key's entry; return 1 if there was one. */
int neu_map_remove(map_ptr *mp, object key);

/* The next entry at or after row *pos, or NULL at the end. Start with *pos = 0. */
struct map_row *neu_map_next(map_ptr m, uint32_t *pos);

/* 1 if both maps have the same keys with equal values, in any order. */
int neu_map_equal(map_ptr a, map_ptr b);

/* Sequences of the keys, of the values and of {key, value} pairs, in order. */
object neu_map_keys(map_ptr m);
object neu_map_values(map_ptr m);
object neu_map_pairs(map_ptr m);

/* M_MAP_ENGINE: the engine by itself, for tests/t_map_engine.e */
object neu_map_engine(object x);

#endif
