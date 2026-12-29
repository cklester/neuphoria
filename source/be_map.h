#ifndef BE_MAP_H_
#define BE_MAP_H_

#include "be_runtime.h" /* de_reference() */
#include "execute.h"

/* Maps: see be_map.c. */

struct map_row {
	object key;                 /* NOVALUE if this row's entry was removed */
	object value;
};

/* The keys of a map that was made with fixed names, such as a record: all maps made
   with the same names in the same order share them. A shape is never changed or let go. */
struct map_shape {
	struct map_shape *next;     /* the next one in shapes[] */
	uint64_t *index;            /* as in struct map */
	uint32_t mask;
	uint32_t count;             /* 0 in the shape of all other maps */
	object keys[];
};

struct map {
	/* A map starts like an empty sequence, so ref and cleanup are where they are
	   in every other object, and code that takes a map for a sequence finds no
	   elements in it. Only ref and cleanup are used. */
	struct s1 s;
	struct map_row *rows;       /* the entries, in the order they were added */
	intptr_t count;             /* number of entries */
	uint64_t *index;            /* hash table of the rows, or NULL if there are few */
	uint32_t mask;              /* slots in index, less 1 */
	uint32_t used;              /* rows in use, counting removed entries */
	uint32_t capacity;          /* rows allocated */
	object end;                 /* NOVALUE, the end marker of the empty sequence */
	struct map_shape *shape;    /* if it has any keys, rows and index are not used */
	object fields[];            /* and these are the values of the shape's keys */
};
typedef struct map *map_ptr;

#ifdef MAP_MARK
#define MAKE_MAP(x) MAKE_SEQ(x)
#else
#define MAKE_MAP(x) ( (object) (((uintptr_t)(x) >> 3) | MAP_MASK) )
#endif
#define MAP_PTR(ob) ( (map_ptr) OBJ_ADDRESS(ob) )

/* Make an empty map with one reference and room for size entries. */
map_ptr neu_map_new(intptr_t size);

/* Free a map that has no references left. */
void neu_map_free(map_ptr m);

/* Where key's value is, or NULL if key is not in the map. It holds until the
   map is next changed. */
object_ptr neu_map_find(map_ptr m, object key);

/* These two change *mp. If the map has other references, they first replace *mp
   with a copy, so nobody else sees the change. key is only borrowed. */

/* Set key's value. The map takes over the caller's reference to value. */
void neu_map_put(map_ptr *mp, object key, object value);

/* Remove key's entry; return 1 if there was one. */
int neu_map_remove(map_ptr *mp, object key);

/* Put the next entry at or after row *pos in *row and return 1, or return 0 at the
   end. Start with *pos = 0. The references stay the map's. */
int neu_map_next(map_ptr m, uint32_t *pos, struct map_row *row);

/* 1 if both maps have the same keys with equal values, in any order. */
int neu_map_equal(map_ptr a, map_ptr b);

/* 1 if compare(a, b) is 0. At most one of them is an integer. */
int equal_objects(object a, object b);

/* 0 if they are equal, else -1 or 1. The map with fewer entries comes first;
   if they have as many, the keys decide, smallest first, and then the values
   in the order of their keys. */
int neu_map_compare(map_ptr a, map_ptr b);

/* Sequences of the keys, of the values and of {key, value} pairs, in order. */
object neu_map_keys(map_ptr m);
object neu_map_values(map_ptr m);
object neu_map_pairs(map_ptr m);

/* The rest are for the instructions on maps, and for translated programs, so
   maps are objects here. No reference to key is taken over. */

/* A map from a sequence {key, value, key, value, ...}. */
object MapLiteral(object pairs);

/* The same, if the keys are names that are written in the program: the map gets the
   shape for them. */
object MapRecord(object pairs);

/* The shape for these names, and a map with it whose fields are still to be filled in. */
struct map_shape *MapShape(uint32_t count, const object *keys);
map_ptr NewRecord(struct map_shape *shape);

/* MapGet() and MapSet() for a name that is written in the program: at is where it was in
   the last map. MapField() and MapSetField() are the quick part of these.
   (include/euphoria.h has the same.) */
object MapGetAt(object m, object key, uint32_t *at);
void MapSetAt(object_ptr m, object key, object value, uint32_t *at);

/* m.name: *at is where the name was the last time, and nearly always is again. */
static inline object MapField(object m, object key, uint32_t *at)
{
	struct map *p = MAP_PTR(m);
	uint32_t i = *at;

	if (__builtin_expect(i < p->shape->count && p->shape->keys[i] == key, 1))
		return p->fields[i];
	return MapGetAt(m, key, at);
}

/* m.name = value, which takes over a reference to value */
static inline void MapSetField(object_ptr m, object key, object value, uint32_t *at)
{
	struct map *p = MAP_PTR(*m);
	uint32_t i = *at;

	if (__builtin_expect(i < p->shape->count && p->shape->keys[i] == key && p->s.ref == 1, 1)) {
		object old = p->fields[i];
		p->fields[i] = value;
		DeRef(old);         /* last: this can run a clean-up routine */
	}
	else
		MapSetAt(m, key, value, at);
}

/* m[key]: the value, without a new reference. A run-time error if key is missing. */
object MapGet(object m, object key);

/* (*m)[key] = value. If the map has other references, a copy of it replaces *m
   first. This takes over a reference to value. The old value is let go at the very
   end: if it has a clean-up routine, that may change *m, or move it elsewhere. */
void MapSet(object_ptr m, object key, object value);

/* m, or a copy to replace it with before changing it, if it has other references. */
object MapOwn(object m);

/* m[key], or otherwise if key is missing, with a new reference. */
object MapFind(object m, object key, object otherwise);

int MapHas(object m, object key);

/* Has s, a sequence, an element at place, and is it a map? The type map of
   std/map.e is this. (include/euphoria.h has the same for translated programs.) */
static inline int MapAt(object s, object place)
{
	s1_ptr list;
	intptr_t at;

	if (!IS_SEQUENCE(s))
		return 0;
	list = SEQ_PTR(s);
	if (IS_PACKED_S1(list))
		return 0;       /* it has only numbers */
	if (IS_ATOM_INT(place))
		at = place;
	else if (IS_ATOM_DBL(place)) {
		double d = DBL_PTR(place)->dbl;
		if (!(d >= 1.0 && d <= (double)list->length))
			return 0;
		at = (intptr_t)d;
	}
	else
		return 0;
	return at >= 1 && at <= list->length && IS_MAP(list->base[at]);
}

/* The top of a loop over m, whose row the loop has got to is *row, 0 at first. Put
   the next entry in *key and *value and return 1, or return 0 if that was all. */
int MapNext(object m, object_ptr row, object_ptr key, object_ptr value);

/* m[key] as the target of further subscripts, after MapOwn(m): where the value
   is. A run-time error if key is missing. */
object_ptr MapElement(object m, object key);

/* remove(m, key) with *target as the result. The third argument of remove() is
   for sequences; the parser makes it the same as the second if it is left out. */
void MapRemove(object_ptr target, object m, object key, object stop);

object MapLength(object m);

/* A number for hash(). Equal maps have the same one. */
uint64_t neu_map_hash(map_ptr m);

/* A copy of a sequence or a map, with one reference; it drops one to x. */
object CopyObject(object x);

/* Report the use of a map in arithmetic and the like. */
void MapInExpression();

/* M_MAP: what std/data.e is made of */
object neu_map_machine(object x);

#endif
