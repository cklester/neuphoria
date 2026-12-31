/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                                   MAPS                                    */
/*                                                                           */
/*****************************************************************************/
/*
 * A map is a value, as a sequence is: it is copied when it is changed while
 * something else still refers to it (see make_unique).
 *
 * Its storage is an array of {key, value} rows in the order they were added, so
 * going through a map is a walk along an array.
 *
 * Up to SMALL_MAP entries, that is all: a lookup compares the key with each
 * row's. A larger map also has an index, an open-addressing hash table with
 * linear probing. Each slot of the index is
 *
 *     hash (high 32 bits) | row number + 1 (low 32 bits)
 *
 * or 0 if it is empty. Having the hash there means that a search seldom looks
 * at a row that is not the one it wants, and that growing the index needs no
 * key to be hashed again.
 *
 * Removing an entry empties its slot at once, moving back any slots after it
 * that could then not be found, so searches never slow down. Its row is only
 * marked as removed; such rows are dropped when the rows fill up or when more
 * than half of them are removed.
 *
 * A map that is made with names from the program, such as a record, is stored in
 * another way, for as long as it keeps those keys. Its values are in an array
 * at the end of the map itself, and the keys are in a shape, which all maps
 * made with the same names share. So a copy has only the values to copy, and
 * the place of a name is the same in all of them. Adding or removing a key
 * makes it a map with rows (see give_rows).
 *
 * Keys are the same if equal() says so, with two differences, both so that the
 * same key always has the same hash: large integers are compared exactly with
 * doubles, not after rounding, and a NaN is the same key as any other NaN.
 */

#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_machine.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_map.h"
#include "be_routine.h"

#define SMALL_MAP 8                 /* the most entries without an index */
#define MIN_ROWS 4
#define MAX_SHAPE 64                /* as in map_literal_opcode() in emit.e */
#define MAX_SLOTS (UINT32_C(1) << 31)
/* Rows for an index of this many slots: it is at most 5/8 full. */
#define ROWS_FOR(slots) ((slots) / 2 + (slots) / 8)

#define SLOT(hash, row) (((uint64_t)(hash) << 32) | ((row) + 1))
#define SLOT_HASH(slot) ((uint32_t)((slot) >> 32))
#define SLOT_ROW(slot) ((uint32_t)(slot) - 1)

#define IS_REMOVED(row) ((row)->key == NOVALUE)

/* the shape of maps that have rows */
static struct map_shape no_shape;

#define HAS_SHAPE(m) ((m)->shape->count != 0)

/********/
/* Keys */
/********/

#define K0 UINT64_C(0xa0761d6478bd642f)
#define K1 UINT64_C(0xe7037ed1a0b428db)
#define K2 UINT64_C(0x8ebc6af09c88c6e3)

static inline uint64_t mix(uint64_t a, uint64_t b)
{
#if INTPTR_MAX == INT32_MAX
	/* no 128-bit product: use the halves of a and b */
	uint64_t ah = a >> 32, al = (uint32_t)a, bh = b >> 32, bl = (uint32_t)b;
	uint64_t cross = ah * bl + (al * bl >> 32);
	uint64_t cross2 = al * bh + (uint32_t)cross;
	return (a * b) ^ (ah * bh + (cross >> 32) + (cross2 >> 32));
#else
	uint128_t r = (uint128_t)a * b;
	return (uint64_t)r ^ (uint64_t)(r >> 64);
#endif
}

/* If a double has an integer's value, return that integer, so that 1.0 and 1
   are the same key. If not, return NOVALUE. */
static object dbl_to_int(object x)
{
	eudouble d = DBL_PTR(x)->dbl;
	object i;

	if (!(d >= MININT_DBL && d < MAXINT_DBL_PLUS1))
		return NOVALUE;
	i = (object)d;
	return (eudouble)i == d ? i : NOVALUE;
}

/* Tested by its bits, because -ffast-math lets a compiler assume that x == x. */
static int is_nan(double d)
{
	uint64_t bits;
	memcpy(&bits, &d, sizeof bits);
	return (bits << 1) > UINT64_C(0xffe0000000000000);
}

#include "be_text.h"

static uint64_t hash_sequence(s1_ptr s);
static uint64_t hash_text(s1_ptr s);
static uint64_t hash_map(map_ptr m);

/* A number to stand for x in a hash: x itself if it is an integer. */
static inline uint64_t hash_word(object x)
{
	if (IS_ATOM_INT(x))
		return (uint64_t)x;
	if (IS_ATOM(x)) {
		object i = dbl_to_int(x);
		double d = (double)DBL_PTR(x)->dbl;
		uint64_t bits;
		if (i != NOVALUE)
			return (uint64_t)i;
		if (is_nan(d))
			return K2;
		memcpy(&bits, &d, sizeof bits);
		return mix(bits ^ K2, K0);
	}
	if (IS_MAP(x))
		return hash_map(MAP_PTR(x));
	if (IS_ROUTINE(x))
		return neu_routine_hash(x);
	if (is_text(x))
		return hash_text(SEQ_PTR(x));
	return hash_sequence(SEQ_PTR_U(x));
}

/* Mix eight words into h. If they are all small, as characters are, four of them
   fit in one word, so that a string takes a quarter of the multiplications. */
#define ALL_SMALL(w) \
	((uint64_t)((w)[0] | (w)[1] | (w)[2] | (w)[3] | (w)[4] | (w)[5] | (w)[6] | (w)[7]) < 0x10000)

static inline uint64_t mix8(uint64_t h, const uint64_t *w)
{
	if (ALL_SMALL(w))
		return mix((w[0] | w[1] << 16 | w[2] << 32 | w[3] << 48) ^ K0 ^ h,
				   (w[4] | w[5] << 16 | w[6] << 32 | w[7] << 48) ^ K1);
	h = mix(w[0] ^ K0 ^ h, w[1] ^ K1);
	h = mix(w[2] ^ K0 ^ h, w[3] ^ K1);
	h = mix(w[4] ^ K0 ^ h, w[5] ^ K1);
	return mix(w[6] ^ K0 ^ h, w[7] ^ K1);
}

static uint64_t hash_sequence(s1_ptr s)
{
	object_ptr p = s->base + 1;
	intptr_t n = s->length;
	uint64_t h = (uint64_t)n ^ K2;

	/* What a sequence hashes to must depend only on hash_word() of its elements:
	   {97} and {97.0} are the same key. */
	for ( ; n >= 8; n -= 8, p += 8) {
		uint64_t w[8];
		int i;
		if (ALL_SMALL(p)) {
			/* integers: they are their own hash_word() */
			for (i = 0; i < 8; i++)
				w[i] = (uint64_t)p[i];
		}
		else {
			for (i = 0; i < 8; i++)
				w[i] = hash_word(p[i]);
		}
		h = mix8(h, w);
	}
	for ( ; n >= 2; n -= 2, p += 2)
		h = mix(hash_word(p[0]) ^ K0 ^ h, hash_word(p[1]) ^ K1);
	if (n)
		h = mix(hash_word(p[0]) ^ K0 ^ h, K1);
	return mix(h ^ K1, K2);
}

/* four characters of a byte each, as 16 bits each */
static inline uint64_t spread(uint64_t v)
{
	v = (v | v << 16) & UINT64_C(0x0000FFFF0000FFFF);
	return (v | v << 8) & UINT64_C(0x00FF00FF00FF00FF);
}

/* the same as hash_sequence() of the same characters */
static uint64_t hash_text(s1_ptr s)
{
	const unsigned char *d = TEXT_DATA(s);
	int width = TEXT_WIDTH(s);
	intptr_t i = 0, n = PACKED_LEN(s);
	uint64_t h = (uint64_t)n ^ K2;

	for ( ; n - i >= 8; i += 8) {
		if (width == 1) {
			uint64_t v;
			memcpy(&v, d + i, 8);
			h = mix(spread(v & 0xFFFFFFFF) ^ K0 ^ h, spread(v >> 32) ^ K1);
		}
		else {
			uint64_t w[8];
			int j;
			for (j = 0; j < 8; j++)
				w[j] = text_get(d, width, i + j);
			h = mix8(h, w);
		}
	}
	if (width == 1) {
		for ( ; n - i >= 2; i += 2)
			h = mix((uint64_t)d[i] ^ K0 ^ h, (uint64_t)d[i + 1] ^ K1);
		if (i < n)
			h = mix((uint64_t)d[i] ^ K0 ^ h, K1);
		return mix(h ^ K1, K2);
	}
	for ( ; n - i >= 2; i += 2)
		h = mix(text_get(d, width, i) ^ K0 ^ h, text_get(d, width, i + 1) ^ K1);
	if (i < n)
		h = mix(text_get(d, width, i) ^ K0 ^ h, K1);
	return mix(h ^ K1, K2);
}

/* A map as a key: a sum, because the order of its entries does not count. */
static uint64_t hash_map(map_ptr m)
{
	uint64_t h = K1;
	uint32_t pos = 0;
	struct map_row row;

	while (neu_map_next(m, &pos, &row))
		h += mix(hash_word(row.key) ^ K0, hash_word(row.value) ^ K1);
	return mix(h ^ K0, (uint64_t)m->count ^ K2);
}

uint64_t neu_map_hash(map_ptr m)
{
	return hash_map(m);
}

static inline uint32_t hash_key(object key)
{
	return (uint32_t)(is_text(key) ? hash_text(SEQ_PTR(key))
								   : IS_SEQUENCE(key) ? hash_sequence(SEQ_PTR_U(key))
								   : mix(hash_word(key) ^ K0, K1));
}

static int same_map(map_ptr a, map_ptr b, int (*same)(object, object));

/* whether two sequences, at least one of them compact text, are equal */
static inline int same_text(object a, object b)
{
	if (is_text(a) && is_text(b))
		return text_equal(SEQ_PTR(a), SEQ_PTR(b));
	if (SEQ_LEN(a) != SEQ_LEN(b))
		return 0;
	return (is_text(a) ? text_compare_list(SEQ_PTR(a), SEQ_PTR_U(b))
					   : text_compare_list(SEQ_PTR(b), SEQ_PTR_U(a))) == 0;
}

static int same_key(object a, object b)
{
	if (a == b)
		return 1;
	if (IS_ATOM_INT(a) && IS_ATOM_INT(b))
		return 0;
	if (IS_ATOM(a)) {
		double da, db;
		if (!IS_ATOM(b))
			return 0;
		if (IS_ATOM_INT(a))
			return dbl_to_int(b) == a;
		if (IS_ATOM_INT(b))
			return dbl_to_int(a) == b;
		da = (double)DBL_PTR(a)->dbl;
		db = (double)DBL_PTR(b)->dbl;
		if (is_nan(da) || is_nan(db))
			return is_nan(da) && is_nan(db);
		return DBL_PTR(a)->dbl == DBL_PTR(b)->dbl;
	}
	else if (IS_MAP(a)) {
		return IS_MAP(b) && same_map(MAP_PTR(a), MAP_PTR(b), same_key);
	}
	else if (IS_ROUTINE(a)) {
		return IS_ROUTINE(b) && neu_routine_compare(a, b) == 0;
	}
	else {
		s1_ptr sa, sb;
		object_ptr pa, pb;
		intptr_t n;
		if (!IS_SEQUENCE(b))
			return 0;
		if (is_text(a) || is_text(b))
			return same_text(a, b);
		sa = SEQ_PTR_U(a);
		sb = SEQ_PTR_U(b);
		n = sa->length;
		if (n != sb->length)
			return 0;
		pa = sa->base + 1;
		pb = sb->base + 1;
		/* Strings that get this far are nearly always equal: compare eight
		   elements at a time for as long as they are. */
		for ( ; n >= 8; n -= 8, pa += 8, pb += 8) {
			object differ = 0;
			int i;
			for (i = 0; i < 8; i++)
				differ |= pa[i] ^ pb[i];
			if (differ)
				break;
		}
		for ( ; n > 0; n--, pa++, pb++) {
			if (*pa != *pb && !same_key(*pa, *pb))
				return 0;
		}
		return 1;
	}
}

/* same_key(), but quick to say no: keys in one map are often of one length and
   begin alike ("item1", "item2"), so look at the last element first. */
static inline int same_key_quick(object a, object b)
{
	if (IS_ATOM_INT(a) && IS_ATOM_INT(b))
		return a == b;
	if (IS_SEQUENCE(a) && IS_SEQUENCE(b)) {
		s1_ptr sa, sb;
		object la, lb;
		if (is_text(a) || is_text(b))
			return same_text(a, b);
		sa = SEQ_PTR_U(a);
		sb = SEQ_PTR_U(b);
		if (sa->length != sb->length)
			return 0;
		if (sa->length > 0) {
			la = sa->base[sa->length];
			lb = sb->base[sb->length];
			if (la != lb && IS_ATOM_INT(la) && IS_ATOM_INT(lb))
				return 0;
		}
	}
	return same_key(a, b);
}

/* The integer for a double that has an integer's value, else x. */
static inline object plain_key(object x)
{
	if (!IS_ATOM_INT(x) && IS_ATOM(x)) {
		object i = dbl_to_int(x);
		if (i != NOVALUE)
			return i;
	}
	return x;
}

/*************/
/* Searching */
/*************/

#define NOT_FOUND UINT32_MAX

/* Return key's row or NOT_FOUND. If the map has an index, *slot is then the
   slot with that row or the empty one that ended the search. */
static inline uint32_t find_row(map_ptr m, object key, uint32_t hash, uint32_t *slot)
{
	uint32_t i;

	if (m->index == NULL) {
		struct map_row *row = m->rows;
		uint32_t used = m->used;
		/* The name of a field is nearly always the same object as the key: the
		   parser makes one of each name. So first only see whether it is that. */
		for (i = 0; i < used; i++)
			if (row[i].key == key)
				return i;
		for (i = 0; i < used; i++, row++) {
			if (!IS_REMOVED(row) && same_key_quick(row->key, key))
				return i;
		}
		return NOT_FOUND;
	}

	for (i = hash & m->mask; ; i = (i + 1) & m->mask) {
		uint64_t s = m->index[i];
		if (s == 0) {
			*slot = i;
			return NOT_FOUND;
		}
		if (SLOT_HASH(s) == hash && same_key(m->rows[SLOT_ROW(s)].key, key)) {
			*slot = i;
			return SLOT_ROW(s);
		}
	}
}

/* Return the place of key in a shape, or NOT_FOUND. */
static uint32_t find_field(struct map_shape *shape, object key)
{
	uint32_t i, n = shape->count;

	if (!IS_SEQUENCE(key))
		return NOT_FOUND;
	/* the parser makes one object of each name, so it is nearly always that */
	for (i = 0; i < n; i++)
		if (shape->keys[i] == key)
			return i;
	if (shape->index) {
		uint32_t hash = hash_key(key);
		uint64_t s;
		for (i = hash & shape->mask; (s = shape->index[i]) != 0; i = (i + 1) & shape->mask)
			if (SLOT_HASH(s) == hash && same_key(shape->keys[SLOT_ROW(s)], key))
				return SLOT_ROW(s);
	}
	else {
		for (i = 0; i < n; i++)
			if (same_key_quick(shape->keys[i], key))
				return i;
	}
	return NOT_FOUND;
}

object_ptr neu_map_find(map_ptr m, object key)
{
	uint32_t row, slot;

	if (HAS_SHAPE(m)) {
		row = find_field(m->shape, key);
		return row == NOT_FOUND ? NULL : &m->fields[row];
	}
	key = plain_key(key);
	row = find_row(m, key, m->index ? hash_key(key) : 0, &slot);
	return row == NOT_FOUND ? NULL : &m->rows[row].value;
}

int neu_map_next(map_ptr m, uint32_t *pos, struct map_row *row)
{
	if (HAS_SHAPE(m)) {
		if (*pos >= m->shape->count)
			return 0;
		row->key = m->shape->keys[*pos];
		row->value = m->fields[*pos];
		++*pos;
		return 1;
	}
	while (*pos < m->used) {
		*row = m->rows[(*pos)++];
		if (!IS_REMOVED(row))
			return 1;
	}
	return 0;
}

/***********/
/* Storage */
/***********/

/* Put a slot in an index that has room and no entry with its key. */
static inline void add_slot(uint64_t *index, uint32_t mask, uint64_t s)
{
	uint32_t i = SLOT_HASH(s) & mask;
	while (index[i])
		i = (i + 1) & mask;
	index[i] = s;
}

/* Allocate rows, and an index if it takes one, for at least size entries. */
static void allocate(map_ptr m, uintptr_t size)
{
	if (size <= SMALL_MAP) {
		m->capacity = size <= MIN_ROWS ? MIN_ROWS : SMALL_MAP;
		m->index = NULL;
		m->mask = 0;
	}
	else {
		uint32_t slots = 16;
		size_t bytes;
		while (ROWS_FOR(slots) < size) {
			if (slots == MAX_SLOTS)
				SpaceMessage();
			slots *= 2;
		}
		bytes = (size_t)slots * sizeof(uint64_t);
		m->capacity = ROWS_FOR(slots);
		m->mask = slots - 1;
		m->index = (uint64_t *)EMalloc(bytes);
		memset(m->index, 0, bytes);
	}
	m->rows = (struct map_row *)EMalloc((size_t)m->capacity * sizeof(struct map_row));
}

/* Fill in the part that looks like an empty sequence. */
static void start_map(map_ptr m)
{
	m->end = NOVALUE;
	m->s.base = &m->end - 1;
	m->s.length = 0;
#ifdef MAP_MARK
	m->s.postfill = MAP_MARK;
#else
	m->s.postfill = 0;
#endif
	m->s.cleanup = 0;
	m->s.ref = 1;
}

map_ptr neu_map_new(intptr_t size)
{
	map_ptr m = (map_ptr)EMalloc(sizeof(struct map));
	start_map(m);
	m->count = 0;
	m->used = 0;
	m->shape = &no_shape;
	allocate(m, size > 0 ? (uintptr_t)size : 0);
	return m;
}

/* Move the map to storage for at least size entries, without its removed rows.
   size is at least the map's length. */
static void resize(map_ptr m, uintptr_t size)
{
	struct map_row *old_rows = m->rows;
	uint64_t *old_index = m->index;
	uint32_t old_mask = m->mask;
	uint32_t old_used = m->used;
	int moved = m->count != old_used;
	uint32_t i, n = 0;

	allocate(m, size);
	if (!moved) {
		memcpy(m->rows, old_rows, (size_t)old_used * sizeof(struct map_row));
		n = old_used;
	}
	else {
		for (i = 0; i < old_used; i++) {
			if (!IS_REMOVED(&old_rows[i])) {
				m->rows[n] = old_rows[i];
				old_rows[i].value = n++;    /* where it went, for the index */
			}
		}
	}
	m->used = n;

	if (m->index) {
		if (old_index) {
			for (i = 0; i <= old_mask; i++) {
				uint64_t s = old_index[i];
				if (s) {
					if (moved)
						s = SLOT(SLOT_HASH(s), (uint32_t)old_rows[SLOT_ROW(s)].value);
					add_slot(m->index, m->mask, s);
				}
			}
		}
		else {
			for (i = 0; i < n; i++)
				add_slot(m->index, m->mask, SLOT(hash_key(m->rows[i].key), i));
		}
	}
	if (old_index)
		EFree((char *)old_index);
	EFree((char *)old_rows);
}

/**********/
/* Shapes */
/**********/

#define SHAPE_LISTS 256
static struct map_shape *shapes[SHAPE_LISTS];

struct map_shape *MapShape(uint32_t count, const object *keys)
{
	struct map_shape *shape, **list;
	uint64_t h = count;
	uint32_t i;

	for (i = 0; i < count; i++)
		h = (h ^ (uint64_t)keys[i]) * K0;
	list = &shapes[(h >> 32) % SHAPE_LISTS];
	for (shape = *list; shape != NULL; shape = shape->next)
		if (shape->count == count && memcmp(shape->keys, keys, count * sizeof(object)) == 0)
			return shape;

	shape = (struct map_shape *)EMalloc(sizeof(struct map_shape) + count * sizeof(object));
	shape->count = count;
	shape->index = NULL;
	shape->mask = 0;
	for (i = 0; i < count; i++) {
		shape->keys[i] = keys[i];
		Ref(keys[i]);
	}
	if (count > SMALL_MAP) {
		uint32_t slots = 16;
		while (ROWS_FOR(slots) < count)
			slots *= 2;
		shape->mask = slots - 1;
		shape->index = (uint64_t *)EMalloc(slots * sizeof(uint64_t));
		memset(shape->index, 0, slots * sizeof(uint64_t));
		for (i = 0; i < count; i++)
			add_slot(shape->index, shape->mask, SLOT(hash_key(keys[i]), i));
	}
	shape->next = *list;
	*list = shape;
	return shape;
}

map_ptr NewRecord(struct map_shape *shape)
{
	map_ptr m = (map_ptr)EMalloc(sizeof(struct map) + shape->count * sizeof(object));

	start_map(m);
	m->rows = NULL;
	m->index = NULL;
	m->mask = 0;
	m->capacity = 0;
	m->used = 0;
	m->count = shape->count;
	m->shape = shape;
	return m;
}

/* Before a key is added or removed: put the fields in rows. */
static void give_rows(map_ptr m, uintptr_t size)
{
	struct map_shape *shape = m->shape;
	uint32_t i;

	allocate(m, size);
	m->shape = &no_shape;
	m->used = shape->count;
	for (i = 0; i < shape->count; i++) {
		m->rows[i].key = shape->keys[i];
		Ref(m->rows[i].key);
		m->rows[i].value = m->fields[i];
		if (m->index)
			add_slot(m->index, m->mask, SLOT(hash_key(shape->keys[i]), i));
	}
}

/* A copy with one reference; it shares the keys and values. */
static map_ptr copy_map(map_ptr m)
{
	map_ptr c;
	size_t bytes = (size_t)m->capacity * sizeof(struct map_row);
	uint32_t i;

	if (HAS_SHAPE(m)) {
		uint32_t n = m->shape->count;
		c = NewRecord(m->shape);
		for (i = 0; i < n; i++) {
			object value = m->fields[i];
			Ref(value);
			c->fields[i] = value;
		}
		return c;
	}
	c = (map_ptr)EMalloc(sizeof(struct map));

	*c = *m;
	start_map(c);
	c->rows = (struct map_row *)EMalloc(bytes);
	memcpy(c->rows, m->rows, (size_t)m->used * sizeof(struct map_row));
	for (i = 0; i < c->used; i++) {
		if (!IS_REMOVED(&c->rows[i])) {
			Ref(c->rows[i].key);
			Ref(c->rows[i].value);
		}
	}
	if (m->index) {
		bytes = ((size_t)m->mask + 1) * sizeof(uint64_t);
		c->index = (uint64_t *)EMalloc(bytes);
		memcpy(c->index, m->index, bytes);
	}
	return c;
}

static map_ptr make_unique(map_ptr *mp)
{
	map_ptr m = *mp;
	if (m->s.ref > 1) {
		*mp = copy_map(m);
		m->s.ref--;
	}
	return *mp;
}

/* Freeing a map can free other maps, and so on. They wait in a list instead of
   each being freed inside the last, which could overflow the stack. */
static map_ptr to_free = NULL;      /* linked through s.base */
static int freeing = 0;

void neu_map_free(map_ptr m)
{
	uint32_t i;

	m->s.base = (object_ptr)to_free;
	to_free = m;
	if (freeing)
		return;

	while ((m = to_free) != NULL) {
		to_free = (map_ptr)m->s.base;
		m->s.base = &m->end - 1;
		if (m->s.cleanup) {
			cleanup_object(MAKE_MAP(m));
			if (m->s.ref > 0)
				continue;           /* the clean-up routine kept it */
		}
		freeing = 1;
		if (HAS_SHAPE(m)) {
			uint32_t n = m->shape->count;
			for (i = 0; i < n; i++) {
				object value = m->fields[i];
				DeRef(value);
			}
			freeing = 0;
			EFree((char *)m);
			continue;
		}
		for (i = 0; i < m->used; i++) {
			object key = m->rows[i].key;
			if (key != NOVALUE) {
				object value = m->rows[i].value;
				DeRef(key);
				DeRef(value);
			}
		}
		freeing = 0;
		if (m->index)
			EFree((char *)m->index);
		EFree((char *)m->rows);
		EFree((char *)m);
	}
}

/************/
/* Changing */
/************/

/* DeRef() can run a program's own clean-up routine, which may use the map: the
   two routines below call it last, when the map is whole again. */

void neu_map_put(map_ptr *mp, object key, object value)
{
	map_ptr m = make_unique(mp);
	object plain;
	uint32_t hash, slot, row;

	if (HAS_SHAPE(m)) {
		row = find_field(m->shape, key);
		if (row != NOT_FOUND) {
			object old = m->fields[row];
			m->fields[row] = value;
			DeRef(old);
			return;
		}
		give_rows(m, m->shape->count + 1);
	}
	plain = plain_key(key);
	hash = m->index ? hash_key(plain) : 0;
	row = find_row(m, plain, hash, &slot);
	if (row != NOT_FOUND) {
		object old = m->rows[row].value;
		m->rows[row].value = value;
		DeRef(old);
		return;
	}

	if (m->used == m->capacity) {
		/* If a quarter of the rows are removed ones, dropping them makes
		   enough room; if not, double the size. */
		uintptr_t size = m->capacity;
		if (m->used - m->count < m->used / 4)
			size *= 2;
		resize(m, size);
		if (m->index) {
			hash = hash_key(plain);
			for (slot = hash & m->mask; m->index[slot]; slot = (slot + 1) & m->mask)
				;
		}
	}

	/* A double with a clean-up routine stays as it is, to keep it alive. */
	if (plain != key && SEQ_PTR_U(key)->cleanup)
		plain = key;
	Ref(plain);
	row = m->used++;
	m->rows[row].key = plain;
	m->rows[row].value = value;
	if (m->index)
		m->index[slot] = SLOT(hash, row);
	m->count++;
}

/* Empty a slot, then move back the ones after it that a search starting at
   their own place would no longer reach. */
static void remove_slot(map_ptr m, uint32_t hole)
{
	uint32_t mask = m->mask;
	uint32_t i = hole;
	uint64_t s;

	while ((s = m->index[i = (i + 1) & mask]) != 0) {
		uint32_t home = SLOT_HASH(s) & mask;
		if (((i - home) & mask) >= ((i - hole) & mask)) {
			m->index[hole] = s;
			hole = i;
		}
	}
	m->index[hole] = 0;
}

int neu_map_remove(map_ptr *mp, object key)
{
	map_ptr m = *mp;
	uint32_t hash, slot, row;
	object old_key, old_value;

	if (HAS_SHAPE(m)) {
		if (find_field(m->shape, key) == NOT_FOUND)
			return 0;
		m = make_unique(mp);
		give_rows(m, m->shape->count);
	}
	key = plain_key(key);
	hash = m->index ? hash_key(key) : 0;
	row = find_row(m, key, hash, &slot);
	if (row == NOT_FOUND)
		return 0;

	m = make_unique(mp);        /* a copy has the same rows and slots */
	old_key = m->rows[row].key;
	old_value = m->rows[row].value;
	if (m->index)
		remove_slot(m, slot);
	m->rows[row].key = NOVALUE;
	m->count--;
	while (m->used && IS_REMOVED(&m->rows[m->used - 1]))
		m->used--;
	if (m->used > SMALL_MAP && m->count < m->used / 2) {
		/* leave room to grow, so that adding does not resize it at once */
		resize(m, m->count + m->count / 2);
	}
	DeRef(old_key);
	DeRef(old_value);
	return 1;
}

/***************/
/* Whole maps  */
/***************/

static int same_map(map_ptr a, map_ptr b, int (*same)(object, object))
{
	uint32_t pos = 0;
	struct map_row row;

	if (a == b)
		return 1;
	if (a->count != b->count)
		return 0;
	while (neu_map_next(a, &pos, &row)) {
		object_ptr value = HAS_SHAPE(a) && a->shape == b->shape ? &b->fields[pos - 1]
			: neu_map_find(b, row.key);
		if (value == NULL)
			return 0;
		if (*value != row.value) {
			if (IS_ATOM_INT(*value) && IS_ATOM_INT(row.value))
				return 0;
			if (!same(*value, row.value))
				return 0;
		}
	}
	return 1;
}

int equal_objects(object a, object b)
{
	if (IS_SEQUENCE(a) && IS_SEQUENCE(b)) {
		if (is_text(a) || is_text(b))
			return same_text(a, b);
		if (IS_PACKED_S1(SEQ_PTR(a)) && IS_PACKED_S1(SEQ_PTR(b)))
			return packed_compare(SEQ_PTR(a), SEQ_PTR(b)) == 0;
		s1_ptr sa = SEQ_PTR_U(a), sb = SEQ_PTR_U(b);
		object_ptr x = sa->base, y = sb->base;
		intptr_t n = sa->length;

		if (n != sb->length)
			return 0;
		while (--n >= 0) {
			++x;
			++y;
			if (*x == *y)
				continue;
			if (IS_ATOM_INT(*x) && IS_ATOM_INT(*y))
				return 0;
			if (!equal_objects(*x, *y))
				return 0;
		}
		return 1;
	}
	if (IS_MAP(a) && IS_MAP(b))
		return neu_map_equal(MAP_PTR(a), MAP_PTR(b));
	return compare(a, b) == 0;
}

int neu_map_equal(map_ptr a, map_ptr b)
{
	return same_map(a, b, equal_objects);
}

static int compare_any(object a, object b)
{
	if (IS_ATOM_INT(a) && IS_ATOM_INT(b))
		return a < b ? -1 : a > b;
	return (int)compare(a, b);
}

static int compare_rows(const void *a, const void *b)
{
	return compare_any(((const struct map_row *)a)->key, ((const struct map_row *)b)->key);
}

static struct map_row *sorted_rows(map_ptr m)
{
	struct map_row *rows = (struct map_row *)EMalloc((size_t)m->count * sizeof *rows);
	uint32_t pos = 0;
	intptr_t i;

	for (i = 0; i < m->count; i++)
		neu_map_next(m, &pos, &rows[i]);
	qsort(rows, (size_t)m->count, sizeof *rows, compare_rows);
	return rows;
}

int neu_map_compare(map_ptr a, map_ptr b)
{
	struct map_row *ra, *rb;
	intptr_t i, n = a->count;
	int c = 0;

	if (n != b->count)
		return n < b->count ? -1 : 1;
	if (neu_map_equal(a, b))
		return 0;
	ra = sorted_rows(a);
	rb = sorted_rows(b);
	for (i = 0; i < n && c == 0; i++)
		c = compare_any(ra[i].key, rb[i].key);
	for (i = 0; i < n && c == 0; i++)
		c = compare_any(ra[i].value, rb[i].value);
	EFree((char *)ra);
	EFree((char *)rb);
	return c;
}

object neu_map_keys(map_ptr m)
{
	s1_ptr s = NewS1(m->count);
	object_ptr to = s->base;
	uint32_t pos = 0;
	struct map_row row;

	while (neu_map_next(m, &pos, &row)) {
		Ref(row.key);
		*++to = row.key;
	}
	return MAKE_SEQ(s);
}

object neu_map_values(map_ptr m)
{
	s1_ptr s = NewS1(m->count);
	object_ptr to = s->base;
	uint32_t pos = 0;
	struct map_row row;

	while (neu_map_next(m, &pos, &row)) {
		Ref(row.value);
		*++to = row.value;
	}
	return MAKE_SEQ(s);
}

object neu_map_pairs(map_ptr m)
{
	s1_ptr s = NewS1(m->count);
	object_ptr to = s->base;
	uint32_t pos = 0;
	struct map_row row;

	while (neu_map_next(m, &pos, &row)) {
		s1_ptr pair = NewS1(2);
		Ref(row.key);
		Ref(row.value);
		pair->base[1] = row.key;
		pair->base[2] = row.value;
		*++to = MAKE_SEQ(pair);
	}
	return MAKE_SEQ(s);
}

/****************/
/* Instructions */
/****************/

/* Report that key is missing, and show it if it is short. */
static void missing_key(object key)
{
	char text[60];

	if (IS_ATOM_INT(key))
		snprintf(text, sizeof text, "%" PRIdPTR, key);
	else if (IS_ATOM(key))
		snprintf(text, sizeof text, "%.10g", (double)DBL_PTR(key)->dbl);
	else if (IS_SEQUENCE(key)) {
		s1_ptr s = SEQ_PTR_U(key);
		int i, shown = s->length > 40 ? 40 : (int)s->length;
		text[0] = '"';
		for (i = 1; i <= shown; i++) {
			object c = s->base[i];
			if (!IS_ATOM_INT(c) || c < ' ' || c > '~')
				RTFatal("a key (a sequence of length %ld) is not in the map", (long)s->length);
			text[i] = (char)c;
		}
		strcpy(text + i, s->length > shown ? "\"..." : "\"");
	}
	else
		RTFatal("a key (a %s) is not in the map", kind_of(key));
	RTFatal("key %s is not in the map", text);
}

void MapInExpression()
{
	RTFatal("a map cannot be used in arithmetic, or with = < > and the like\n"
		"(use equal() or compare() to compare maps)");
}

object MapLiteral(object pairs)
{
	s1_ptr s = SEQ_PTR_U(pairs);
	map_ptr m = neu_map_new(s->length / 2);
	intptr_t i;

	for (i = 1; i < s->length; i += 2) {
		object value = s->base[i + 1];
		Ref(value);
		neu_map_put(&m, s->base[i], value);
	}
	return MAKE_MAP(m);
}

object MapRecord(object pairs)
{
	s1_ptr s = SEQ_PTR_U(pairs);
	uint32_t i, n = (uint32_t)(s->length / 2);
	object keys[MAX_SHAPE];
	map_ptr m;

	if (n == 0 || n > MAX_SHAPE)
		return MapLiteral(pairs);
	for (i = 0; i < n; i++)
		keys[i] = s->base[2 * i + 1];
	m = NewRecord(MapShape(n, keys));
	for (i = 0; i < n; i++) {
		object value = s->base[2 * i + 2];
		Ref(value);
		m->fields[i] = value;
	}
	return MAKE_MAP(m);
}

object MapGetAt(object m, object key, uint32_t *at)
{
	map_ptr p = MAP_PTR(m);
	uint32_t i;

	if (HAS_SHAPE(p) && (i = find_field(p->shape, key)) != NOT_FOUND) {
		*at = i;
		return p->fields[i];
	}
	return MapGet(m, key);
}

void MapSetAt(object_ptr m, object key, object value, uint32_t *at)
{
	map_ptr p = MAP_PTR(*m);
	uint32_t i = *at;
	object old;

	if (!(i < p->shape->count && p->shape->keys[i] == key)) {
		if (!HAS_SHAPE(p) || (i = find_field(p->shape, key)) == NOT_FOUND) {
			MapSet(m, key, value);
			return;
		}
		*at = i;
	}
	p = make_unique(&p);
	*m = MAKE_MAP(p);
	old = p->fields[i];
	p->fields[i] = value;
	DeRef(old);
}

object MapGet(object m, object key)
{
	object_ptr value = neu_map_find(MAP_PTR(m), key);
	if (value == NULL)
		missing_key(key);
	return *value;
}

static map_ptr need_map(object m)
{
	if (!IS_MAP(m))
		RTFatal("%s was passed where a map is required", IS_ATOM(m) ? "an atom" : IS_ROUTINE(m) ? "a routine" : "a sequence");
	return MAP_PTR(m);
}

object MapFind(object m, object key, object otherwise)
{
	object_ptr value = neu_map_find(need_map(m), key);
	if (value != NULL)
		otherwise = *value;
	Ref(otherwise);
	return otherwise;
}

int MapHas(object m, object key)
{
	return neu_map_find(need_map(m), key) != NULL;
}

int MapNext(object m, object_ptr row, object_ptr key, object_ptr value)
{
	uint32_t pos = (uint32_t)*row;
	struct map_row r;
	object old_key, old_value;

	if (!IS_MAP(m))
		RTFatal("a for loop with => goes through a map, not %s", IS_ATOM(m) ? "an atom" : IS_ROUTINE(m) ? "a routine" : "a sequence");
	if (!neu_map_next(MAP_PTR(m), &pos, &r))
		return 0;
	*row = pos;
	old_key = *key;
	old_value = *value;
	*key = r.key;
	Ref(*key);
	*value = r.value;
	Ref(*value);
	DeRef(old_key);         /* last, as this can run a clean-up routine */
	DeRef(old_value);
	return 1;
}

object MapOwn(object m)
{
	map_ptr p = MAP_PTR(m);
	return MAKE_MAP(make_unique(&p));
}

void MapSet(object_ptr m, object key, object value)
{
	map_ptr p = MAP_PTR(*m);
	*m = MAKE_MAP(make_unique(&p));
	neu_map_put(&p, key, value);    /* p stays: it has just one reference */
}

object_ptr MapElement(object m, object key)
{
	object_ptr value = neu_map_find(MAP_PTR(m), key);
	if (value == NULL)
		missing_key(key);
	return value;
}

void MapRemove(object_ptr target, object m, object key, object stop)
{
	map_ptr p = MAP_PTR(m);

	if (key != stop && ((IS_ATOM_INT(key) && IS_ATOM_INT(stop)) || !equal_objects(key, stop)))
		RTFatal("remove() takes one key of a map, not a range");
	if (*target == m && p->s.ref == 1)
		neu_map_remove(&p, key);
	else {
		object old = *target;
		p->s.ref++;
		neu_map_remove(&p, key);
		*target = MAKE_MAP(p);
		DeRef(old);
	}
}

object MapLength(object m)
{
	return MAP_PTR(m)->count;
}

object CopyObject(object x)
{
	map_ptr c;
	if (!IS_MAP(x))
		return MAKE_SEQ(SequenceCopy(is_text(x) ? SEQ_PTR(x) : SEQ_PTR_U(x)));
	c = copy_map(MAP_PTR(x));
	DeRefDS(x);
	return MAKE_MAP(c);
}

/* machine_func(M_MAP, {operation, map, ...}): std/data.e is made of these. (The
   compiler has instructions for the first two and MAP_AT_PLACE: see map_opcode()
   in emit.e.) */
enum {
	DATA_HAS = 1,            /* {map, key} */
	DATA_GET,                /* {map, key, default} */
	MAP_KEYS,               /* {map} */
	MAP_VALUES,             /* {map} */
	MAP_PAIRS,              /* {map} */
	MAP_FROM_PAIRS,         /* {{{key, value}, ...}} */
	MAP_FROM_LIST,          /* {{key, value, ...}} */
	MAP_CHECK_STORAGE,      /* {map}  -> 0, or what is wrong with it */
	MAP_WITH_ROOM,          /* {size} -> an empty map with room for that many */
	MAP_NEXT_ENTRY,         /* {map, row}  -> {key, value, next row}, or 0; for eu.ex */
	MAP_AT_PLACE            /* {sequence, place} -> is there a map at that place? */
};

static int check_map(map_ptr m)
{
	uint32_t i, slot, live = 0, slots = 0;

	if (HAS_SHAPE(m)) {
		struct map_shape *shape = m->shape;
		for (i = 0; i < shape->count; i++)
			if (find_field(shape, shape->keys[i]) != i)
				return 2;
		if (m->count != shape->count)
			return 3;
		if (m->s.length != 0 || m->s.base[1] != NOVALUE)
			return 5;
		return m->rows || m->index || m->used || (shape->index == NULL) != (shape->count <= SMALL_MAP) ? 9 : 0;
	}
	if (m->used > m->capacity)
		return 1;
	for (i = 0; i < m->used; i++) {
		if (!IS_REMOVED(&m->rows[i])) {
			live++;
			if (find_row(m, m->rows[i].key, m->index ? hash_key(m->rows[i].key) : 0, &slot) != i)
				return 2;
		}
	}
	if (live != m->count)
		return 3;
	if (m->used > SMALL_MAP && live < m->used / 2)
		return 4;
	if (m->s.length != 0 || m->s.base[1] != NOVALUE)
		return 5;
	if (m->index == NULL)
		return m->capacity > SMALL_MAP ? 6 : 0;
	if (m->capacity > ROWS_FOR(m->mask + 1))
		return 7;
	for (i = 0; i <= m->mask; i++)
		slots += m->index[i] != 0;
	return slots == live ? 0 : 8;
}

static object from_pairs(object pairs)
{
	s1_ptr s;
	map_ptr m;
	intptr_t i;

	if (!IS_SEQUENCE(pairs))
		RTFatal("the pairs for a map must be a sequence");
	s = SEQ_PTR_U(pairs);
	for (i = 1; i <= s->length; i++) {
		if (!IS_SEQUENCE(s->base[i]) || SEQ_PTR_U(s->base[i])->length != 2)
			RTFatal("element %ld of the pairs for a map is not a {key, value} pair", (long)i);
	}
	m = neu_map_new(s->length);
	for (i = 1; i <= s->length; i++) {
		object_ptr pair = SEQ_PTR_U(s->base[i])->base;
		Ref(pair[2]);
		neu_map_put(&m, pair[1], pair[2]);
	}
	return MAKE_MAP(m);
}

object neu_map_machine(object x)
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	map_ptr m;

	if (arg[0] == MAP_FROM_PAIRS)
		return from_pairs(arg[1]);
	if (arg[0] == MAP_FROM_LIST)
		return MapLiteral(arg[1]);
	if (arg[0] == MAP_WITH_ROOM)
		return MAKE_MAP(neu_map_new(IS_ATOM_INT(arg[1]) ? arg[1] : 0));
	if (arg[0] == MAP_NEXT_ENTRY) {
		s1_ptr entry = NewS1(3);
		entry->base[1] = entry->base[2] = ATOM_0;
		entry->base[3] = arg[2];
		if (MapNext(arg[1], &entry->base[3], &entry->base[1], &entry->base[2]))
			return MAKE_SEQ(entry);
		DeRefDS(MAKE_SEQ(entry));
		return ATOM_0;
	}
	if (arg[0] == MAP_AT_PLACE)
		return MapAt(arg[1], arg[2]);
	m = need_map(arg[1]);
	switch (arg[0]) {
		case DATA_HAS:
			return MapHas(arg[1], arg[2]);
		case DATA_GET:
			return MapFind(arg[1], arg[2], arg[3]);
		case MAP_KEYS:
			return neu_map_keys(m);
		case MAP_VALUES:
			return neu_map_values(m);
		case MAP_PAIRS:
			return neu_map_pairs(m);
		case MAP_CHECK_STORAGE:
			return check_map(m);
	}
	RTFatal("unknown map operation");
	return ATOM_0;
}
