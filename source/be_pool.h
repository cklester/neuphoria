/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                         STORAGE FOR SMALL BLOCKS                          */
/*                                                                           */
/*****************************************************************************/
/*
 * Most of what a program allocates is small: short strings, pairs, lists of a few
 * elements. EMalloc() takes these from here, because the malloc() of the system
 * takes several times as long. This file is only for be_alloc.c.
 *
 * All small blocks are in one range of addresses, so to know whether a block is one
 * of them takes one comparison. The range is divided into pages of 64K. All blocks
 * in a page have the same size, and the start of the page tells which, how many are
 * in use and which are free. A page without a block in use can be used for another
 * size, and if there are many of those, their memory goes back to the system.
 *
 * Only one thread may use this, as with the rest of the runtime.
 */

#ifndef BE_POOL_H_
#define BE_POOL_H_ 1

#include <stdint.h>
#include <string.h>

#if INTPTR_MAX == INT64_MAX && defined(ESIMPLE_MALLOC) && !defined(HEAP_CHECK) && !defined(NO_POOL)
#define HAVE_POOL 1

#ifndef _WIN32
#include <sys/mman.h>
#ifndef MAP_ANONYMOUS
#define MAP_ANONYMOUS MAP_ANON
#endif
#ifndef MAP_NORESERVE
#define MAP_NORESERVE 0
#endif
#endif

#define POOL_RANGE ((uintptr_t)1 << 36) /* of addresses: it is not memory yet */
#define PAGE_SIZE_ ((uintptr_t)1 << 16)
#define PAGE_HEAD 64                    /* bytes at the start of a page */
#define COMMIT_PAGES 16                 /* get memory for so many pages at a time */
#define KEEP_EMPTY 256                  /* empty pages that keep their memory */
#define STEP_BITS 4                     /* sizes are multiples of 16 bytes */
#define MAX_SMALL 1024
#define SIZES ((MAX_SMALL >> STEP_BITS) + 1)

struct pool_page {
	void *free;             /* the first free block, which has the address of the next */
	uint32_t used;          /* blocks in use */
	uint32_t fresh;         /* where the part starts that was never used */
	uint32_t size;          /* of each block */
	uint32_t full;          /* there was no free block, so it is not in a list */
	struct pool_page *next, *prev; /* in the list of pages of this size with free blocks */
};

struct pool {
	uint64_t magic;
	uintptr_t base;             /* where the range starts, or NO_RANGE */
	uintptr_t fresh;            /* offset of the first page that was never used */
	uintptr_t committed;        /* offset of the first that has no memory yet */
	struct pool_page *current[SIZES]; /* where the next block of a size comes from */
	struct pool_page *list[SIZES];
	struct pool_page *empty;    /* pages without a block in use */
	uintptr_t empty_count;
	uintptr_t *released;        /* pages whose memory went back to the system */
	uintptr_t released_count, released_room;
	struct pool_page none;      /* current, for a size without pages: it is always full */
};

/* no address is less than POOL_RANGE from here */
#define NO_RANGE ((uintptr_t)1 << 63)

#define POOL_MAGIC UINT64_C(0x4e45552d504f4f31) /* change it if anything above changes */

static struct pool own_pool = { 0, NO_RANGE };
static struct pool *pool = &own_pool;

static int commit_memory(uintptr_t at, uintptr_t size)
{
#ifdef _WIN32
	return VirtualAlloc((void *)at, size, MEM_COMMIT, PAGE_READWRITE) != NULL;
#else
	return mprotect((void *)at, size, PROT_READ | PROT_WRITE) == 0;
#endif
}

static void release_memory(uintptr_t at, uintptr_t size)
{
#ifdef _WIN32
	VirtualFree((void *)at, size, MEM_DECOMMIT);
#else
	/* a new mapping in the place of the old one has none of its memory */
	mmap((void *)at, size, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE | MAP_FIXED, -1, 0);
#endif
}

/* A Euphoria DLL shares the pool of the program that loads it, because either can free
   what the other made. The program tells where it is just before it loads a DLL. */
static void pool_name(char *name, size_t size)
{
#ifdef _WIN32
	snprintf(name, size, "NEUPHORIA_POOL_%lu", (unsigned long)GetCurrentProcessId());
#else
	snprintf(name, size, "NEUPHORIA_POOL_%ld", (long)getpid());
#endif
}

void share_pool(void)
{
	char name[48], where[32];

	if (pool->base == NO_RANGE)
		return;
	pool_name(name, sizeof name);
	snprintf(where, sizeof where, "%llx", (unsigned long long)(uintptr_t)pool);
#ifdef _WIN32
	SetEnvironmentVariableA(name, where);
#else
	setenv(name, where, 1);
#endif
}

static struct pool *shared_pool(void)
{
	char name[48];
	struct pool *shared;
#ifdef _WIN32
	char where[32];
	DWORD length;

	pool_name(name, sizeof name);
	length = GetEnvironmentVariableA(name, where, sizeof where);
	if (length == 0 || length >= sizeof where)
		return NULL;
#else
	char *where;

	pool_name(name, sizeof name);
	where = getenv(name);
	if (where == NULL)
		return NULL;
#endif
	shared = (struct pool *)(uintptr_t)strtoull(where, NULL, 16);
	return shared != NULL && shared->magic == POOL_MAGIC ? shared : NULL;
}

static void init_pool(void)
{
	struct pool *shared = shared_pool();
	uintptr_t base;
	int i;

	if (shared != NULL) {
		pool = shared;
		return;
	}
	for (i = 0; i < SIZES; i++)
		own_pool.current[i] = &own_pool.none;
	own_pool.none.fresh = PAGE_SIZE_;
	own_pool.magic = POOL_MAGIC;
#ifdef _WIN32
	base = (uintptr_t)VirtualAlloc(NULL, POOL_RANGE, MEM_RESERVE, PAGE_NOACCESS);
#else
	{
		void *p = mmap(NULL, POOL_RANGE + PAGE_SIZE_, PROT_NONE,
			MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
		base = p == MAP_FAILED ? 0 : ((uintptr_t)p + PAGE_SIZE_ - 1) & ~(PAGE_SIZE_ - 1);
	}
#endif
	if (base != 0) /* else malloc() does it all */
		own_pool.base = base;
}

static struct pool_page *new_page(void)
{
	struct pool_page *page = pool->empty;

	if (page != NULL) {
		pool->empty = page->next;
		pool->empty_count--;
		return page;
	}
	if (pool->released_count > 0) {
		page = (struct pool_page *)pool->released[pool->released_count - 1];
		if (!commit_memory((uintptr_t)page, PAGE_SIZE_))
			return NULL;
		pool->released_count--;
		return page;
	}
	if (pool->base == NO_RANGE || pool->fresh == POOL_RANGE)
		return NULL;
	if (pool->fresh == pool->committed) {
		if (!commit_memory(pool->base + pool->committed, COMMIT_PAGES * PAGE_SIZE_))
			return NULL;
		pool->committed += COMMIT_PAGES * PAGE_SIZE_;
	}
	page = (struct pool_page *)(pool->base + pool->fresh);
	pool->fresh += PAGE_SIZE_;
	return page;
}

/* The current page for a size has no free block: make some, or change to another page. */
static void *pool_more(unsigned index)
{
	struct pool_page *page = pool->current[index];
	uint32_t size = (uint32_t)index << STEP_BITS, end;
	char *block;

	if (page->fresh + size > PAGE_SIZE_) {
		if (page != &pool->none)
			page->full = 1;
		page = pool->list[index];
		if (page != NULL) {
			pool->list[index] = page->next;
			if (page->next != NULL)
				page->next->prev = NULL;
		}
		else {
			page = new_page();
			if (page == NULL) {
				pool->current[index] = &pool->none;
				return NULL;
			}
			page->free = NULL;
			page->used = 0;
			page->fresh = PAGE_HEAD;
			page->size = size;
			page->full = 0;
		}
		page->next = page->prev = NULL;
		pool->current[index] = page;
	}
	if (page->free == NULL) {
		/* about 4K of blocks, so that a page takes no more memory than it needs */
		end = page->fresh + (size > 4096 / 8 ? 8 * size : 4096 / size * size);
		if (end > PAGE_SIZE_)
			end = page->fresh + (uint32_t)(PAGE_SIZE_ - page->fresh) / size * size;
		for (block = (char *)page + page->fresh; block < (char *)page + end - size; block += size)
			*(void **)block = block + size;
		*(void **)block = NULL;
		page->free = (char *)page + page->fresh;
		page->fresh = end;
	}
	block = page->free;
	page->free = *(void **)block;
	page->used++;
	return block;
}

/* n is not more than MAX_SMALL. The result is NULL if there is no more room. */
static inline void *pool_alloc(uintptr_t n)
{
	unsigned index = (unsigned)((n + !n + (1 << STEP_BITS) - 1) >> STEP_BITS);
	struct pool_page *page = pool->current[index];
	void *block = page != NULL ? page->free : NULL;

	if (block == NULL)
		return page != NULL ? pool_more(index) : NULL;
	page->free = *(void **)block;
	page->used++;
	return block;
}

static inline int in_pool(void *p)
{
	return (uintptr_t)p - pool->base < POOL_RANGE;
}

static inline struct pool_page *page_of(void *p)
{
	return (struct pool_page *)((uintptr_t)p & ~(PAGE_SIZE_ - 1));
}

/* The page was full, or has no block in use now. */
static void pool_page_changed(struct pool_page *page)
{
	unsigned index = page->size >> STEP_BITS;

	if (page->full) {
		page->full = 0;
		page->prev = NULL;
		page->next = pool->list[index];
		if (page->next != NULL)
			page->next->prev = page;
		pool->list[index] = page;
	}
	if (page->used > 0 || page == pool->current[index])
		return;

	if (page->prev != NULL)
		page->prev->next = page->next;
	else
		pool->list[index] = page->next;
	if (page->next != NULL)
		page->next->prev = page->prev;

	if (pool->empty_count >= KEEP_EMPTY) {
		if (pool->released_count == pool->released_room) {
			uintptr_t room = pool->released_room * 2 + 1024;
			uintptr_t *more = pool->released == NULL ? malloc(room * sizeof *more)
				: realloc(pool->released, room * sizeof *more);
			if (more != NULL) {
				pool->released = more;
				pool->released_room = room;
			}
		}
		if (pool->released_count < pool->released_room) {
			release_memory((uintptr_t)page, PAGE_SIZE_);
			pool->released[pool->released_count++] = (uintptr_t)page;
			return;
		}
	}
	page->next = pool->empty;
	pool->empty = page;
	pool->empty_count++;
}

static inline void pool_free(void *p)
{
	struct pool_page *page = page_of(p);

	*(void **)p = page->free;
	page->free = p;
	if (--page->used == 0 || page->full)
		pool_page_changed(page);
}

#endif /* there is a pool */
#endif
