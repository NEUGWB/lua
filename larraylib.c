/*
** $Id: ltablib.c $
** Library for Lua arrays
** See Copyright Notice in lua.h
*/

#define larraylib_c
#define LUA_LIB

#include "lprefix.h"


#include <limits.h>
#include <stddef.h>
#include <string.h>

#include "lua.h"

#include "lauxlib.h"
#include "lualib.h"
#include "llimits.h"


#define array_getn(L,n)	(luaL_checktype(L, n, LUA_TARRAY), luaL_len(L, n))


static int array_create (lua_State *L) {
  lua_Integer n = luaL_optinteger(L, 1, 0);
  luaL_argcheck(L, n >= 0, 1, "size must be non-negative");
  lua_createarray(L, cast(lua_Unsigned, n));
  return 1;
}


static int array_resize (lua_State *L) {
  lua_Integer n = luaL_checkinteger(L, 2);
  luaL_checktype(L, 1, LUA_TARRAY);
  luaL_argcheck(L, n >= 0, 2, "size must be non-negative");
  lua_arrayresize(L, 1, cast(lua_Unsigned, n));
  lua_settop(L, 1);
  return 1;
}


LUALIB_API void luaL_arrayinsert (lua_State *L, int idx, lua_Integer pos) {
  lua_Integer i;
  lua_Integer e;
  idx = lua_absindex(L, idx);
  e = array_getn(L, idx);  /* first empty element */
  if (pos < 0 || pos > e)
    luaL_error(L, "position out of bounds");
  if (e == LUA_MAXINTEGER)
    luaL_error(L, "array too big");
  lua_arrayresize(L, idx, cast(lua_Unsigned, e + 1));
  for (i = e; i > pos; i--) {  /* move up elements */
    lua_geti(L, idx, i - 1);
    lua_seti(L, idx, i);
  }
  lua_seti(L, idx, pos);  /* consumes the value on top */
}


static int ainsert (lua_State *L) {
  lua_Integer pos;
  if (lua_gettop(L) != 3)
    return luaL_error(L, "wrong number of arguments to 'insert'");
  pos = luaL_checkinteger(L, 2);
  luaL_arrayinsert(L, 1, pos);
  return 0;
}


LUALIB_API void luaL_arraypush (lua_State *L, int idx) {
  idx = lua_absindex(L, idx);
  luaL_arrayinsert(L, idx, array_getn(L, idx));
}


static int apush (lua_State *L) {
  if (lua_gettop(L) != 2)
    return luaL_error(L, "wrong number of arguments to 'push'");
  luaL_arraypush(L, 1);
  return 0;
}


LUALIB_API void luaL_arrayremove (lua_State *L, int idx, lua_Integer pos) {
  lua_Integer size;
  idx = lua_absindex(L, idx);
  size = array_getn(L, idx);
  if (pos < 0 || pos >= size)
    luaL_error(L, "position out of bounds");
  lua_geti(L, idx, pos);  /* result = a[pos] */
  for ( ; pos < size - 1; pos++) {
    lua_geti(L, idx, pos + 1);
    lua_seti(L, idx, pos);  /* a[pos] = a[pos + 1] */
  }
  lua_arrayresize(L, idx, cast(lua_Unsigned, size - 1));
}


static int aremove (lua_State *L) {
  lua_Integer size = array_getn(L, 1);
  lua_Integer pos = luaL_optinteger(L, 2, size - 1);
  luaL_argcheck(L, (size == 0) ? pos == -1 : (pos >= 0 && pos < size),
                2, "position out of bounds");
  luaL_arrayremove(L, 1, pos);
  return 1;
}


LUALIB_API void luaL_arraypop (lua_State *L, int idx) {
  lua_Integer size;
  idx = lua_absindex(L, idx);
  size = array_getn(L, idx);
  luaL_arrayremove(L, idx, size - 1);
}


static int apop (lua_State *L) {
  if (lua_gettop(L) != 1)
    return luaL_error(L, "wrong number of arguments to 'pop'");
  luaL_arraypop(L, 1);
  return 1;
}


LUALIB_API void luaL_arraylast (lua_State *L, int idx) {
  lua_Integer size = array_getn(L, idx);
  if (size == 0)
    luaL_error(L, "position out of bounds");
  lua_geti(L, idx, size - 1);
}


static int alast (lua_State *L) {
  if (lua_gettop(L) != 1)
    return luaL_error(L, "wrong number of arguments to 'last'");
  luaL_arraylast(L, 1);
  return 1;
}


/*
** Copy elements (1[f], ..., 1[e]) into (tt[t], tt[t+1], ...).
** Copy backwards when the destination overlaps the source range.
*/
LUALIB_API void luaL_arraymove (lua_State *L, int fromidx,
                                lua_Integer f, lua_Integer e,
                                lua_Integer t, int toidx) {
  fromidx = lua_absindex(L, fromidx);
  toidx = lua_absindex(L, toidx);
  luaL_checktype(L, fromidx, LUA_TARRAY);
  luaL_checktype(L, toidx, LUA_TARRAY);
  if (e >= f) {  /* otherwise, nothing to move */
    lua_Integer n, i;
    lua_Integer srclen = array_getn(L, fromidx);
    lua_Integer dstlen = array_getn(L, toidx);
    if (f < 0 || e >= srclen || t < 0)
      luaL_error(L, "position out of bounds");
    n = e - f + 1;  /* number of elements to move */
    if (t >= dstlen || n > dstlen - t)
      luaL_error(L, "position out of bounds");
    if (t > e || t <= f || !lua_rawequal(L, fromidx, toidx)) {
      for (i = 0; i < n; i++) {
        lua_geti(L, fromidx, f + i);
        lua_seti(L, toidx, t + i);
      }
    }
    else {
      for (i = n - 1; i >= 0; i--) {
        lua_geti(L, fromidx, f + i);
        lua_seti(L, toidx, t + i);
      }
    }
  }
}


static int amove (lua_State *L) {
  lua_Integer f = luaL_checkinteger(L, 2);
  lua_Integer e = luaL_checkinteger(L, 3);
  lua_Integer t = luaL_checkinteger(L, 4);
  int tt = !lua_isnoneornil(L, 5) ? 5 : 1;
  luaL_arraymove(L, 1, f, e, t, tt);
  lua_pushvalue(L, tt);  /* return destination array */
  return 1;
}


static void array_addfield (lua_State *L, luaL_Buffer *b, lua_Integer i) {
  lua_geti(L, 1, i);
  if (l_unlikely(!lua_isstring(L, -1)))
    luaL_error(L, "invalid value (%s) at index %I in array for 'concat'",
                  luaL_typename(L, -1), (LUAI_UACINT)i);
  luaL_addvalue(b);
}


static int aconcat (lua_State *L) {
  luaL_Buffer b;
  lua_Integer last = array_getn(L, 1) - 1;
  size_t lsep;
  const char *sep = luaL_optlstring(L, 2, "", &lsep);
  lua_Integer i = luaL_optinteger(L, 3, 0);
  last = luaL_optinteger(L, 4, last);
  luaL_buffinit(L, &b);
  for (; i < last; i++) {
    array_addfield(L, &b, i);
    luaL_addlstring(&b, sep, lsep);
  }
  if (i == last)  /* add last value (if interval was not empty) */
    array_addfield(L, &b, i);
  luaL_pushresult(&b);
  return 1;
}


static void array_addquoted (luaL_Buffer *b, const char *s, size_t len) {
  luaL_addchar(b, '"');
  while (len--) {
    unsigned char c = cast_uchar(*s++);
    if (c == '"' || c == '\\') {
      luaL_addchar(b, '\\');
      luaL_addchar(b, c);
    }
    else if (c == '\n')
      luaL_addstring(b, "\\n");
    else if (c == '\r')
      luaL_addstring(b, "\\r");
    else if (c == '\t')
      luaL_addstring(b, "\\t");
    else if (c < 32 || c == 127) {
      char buff[5];
      l_sprintf(buff, sizeof(buff), "\\%03d", (int)c);
      luaL_addstring(b, buff);
    }
    else
      luaL_addchar(b, c);
  }
  luaL_addchar(b, '"');
}


static void array_addrepr (lua_State *L, luaL_Buffer *b, int idx,
                           int seen, int depth) {
  lua_Integer i;
  lua_Integer n;
  idx = lua_absindex(L, idx);
  if (depth >= 32) {
    luaL_addstring(b, "<depth limit>");
    return;
  }
  lua_pushvalue(L, idx);
  lua_rawget(L, seen);
  if (lua_toboolean(L, -1)) {
    lua_pop(L, 1);
    luaL_addstring(b, "<cycle>");
    return;
  }
  lua_pop(L, 1);
  lua_pushvalue(L, idx);
  lua_pushboolean(L, 1);
  lua_rawset(L, seen);
  luaL_addchar(b, '[');
  n = array_getn(L, idx);
  for (i = 0; i < n; i++) {
    if (i > 0)
      luaL_addstring(b, ", ");
    lua_geti(L, idx, i);
    switch (lua_type(L, -1)) {
      case LUA_TNIL:
        luaL_addstring(b, "null");
        break;
      case LUA_TSTRING: {
        size_t len;
        const char *s = lua_tolstring(L, -1, &len);
        array_addquoted(b, s, len);
        break;
      }
      case LUA_TARRAY:
        array_addrepr(L, b, -1, seen, depth + 1);
        break;
      default:
        luaL_tolstring(L, -1, NULL);
        luaL_addvalue(b);
        break;
    }
    lua_pop(L, 1);
  }
  luaL_addchar(b, ']');
  lua_pushvalue(L, idx);
  lua_pushnil(L);
  lua_rawset(L, seen);
}


static int array_tostring (lua_State *L) {
  luaL_Buffer b;
  luaL_checktype(L, 1, LUA_TARRAY);
  lua_newtable(L);  /* arrays currently being formatted */
  luaL_buffinit(L, &b);
  array_addrepr(L, &b, 1, 2, 0);
  luaL_pushresult(&b);
  return 1;
}


/* Compare array elements in index order, then compare their lengths. */
static int array_cmp (lua_State *L) {
  lua_Integer i;
  lua_Integer n1 = array_getn(L, 1);
  lua_Integer n2 = array_getn(L, 2);
  lua_Integer n = (n1 < n2) ? n1 : n2;
  if (lua_rawequal(L, 1, 2)) {
    lua_pushinteger(L, 0);
    return 1;
  }
  for (i = 0; i < n; i++) {
    int order;
    lua_geti(L, 1, i);
    lua_geti(L, 2, i);
    if (lua_rawequal(L, -2, -1))
      order = 0;
    else if (lua_isnil(L, -2))
      order = -1;  /* a hole precedes a value */
    else if (lua_isnil(L, -1))
      order = 1;
    else if (lua_compare(L, -2, -1, LUA_OPLT))
      order = -1;
    else if (lua_compare(L, -2, -1, LUA_OPLE))
      order = 0;
    else if (lua_compare(L, -1, -2, LUA_OPLT))
      order = 1;
    else
      return luaL_error(L, "array elements are not ordered");
    lua_pop(L, 2);
    if (order != 0) {
      lua_pushinteger(L, order);
      return 1;
    }
  }
  lua_pushinteger(L, (n1 > n2) - (n1 < n2));
  return 1;
}


/*
** {======================================================
** Pack/unpack
** =======================================================
*/

static int apack (lua_State *L) {
  int i;
  int n = lua_gettop(L);  /* number of elements to pack */
  lua_createarray(L, cast(lua_Unsigned, n));  /* create result array */
  lua_insert(L, 1);  /* put it at index 1 */
  for (i = n; i >= 1; i--)  /* assign elements */
    lua_seti(L, 1, i - 1);
  return 1;  /* return array */
}


static int aunpack (lua_State *L) {
  lua_Unsigned n;
  lua_Integer len = array_getn(L, 1);
  lua_Integer i = luaL_optinteger(L, 2, 0);
  lua_Integer e = luaL_opt(L, luaL_checkinteger, 3, len - 1);
  if (i > e) return 0;  /* empty range */
  n = l_castS2U(e) - l_castS2U(i);  /* number of elements minus 1 */
  if (l_unlikely(n >= (unsigned int)INT_MAX  ||
                 !lua_checkstack(L, (int)(++n))))
    return luaL_error(L, "too many results to unpack");
  for (; i < e; i++) {  /* push arg[i..e - 1] (to avoid overflows) */
    lua_geti(L, 1, i);
  }
  lua_geti(L, 1, e);  /* push last element */
  return (int)n;
}

/* }====================================================== */



/*
** {======================================================
** Quicksort
** (based on 'Algorithms in MODULA-3', Robert Sedgewick;
**  Addison-Wesley, 1993.)
** =======================================================
*/


/*
** Type for array indices. These indices are always limited by INT_MAX,
** so it is safe to cast them to lua_Integer even for Lua 32 bits.
*/
typedef unsigned int IdxT;

typedef struct SortState {
  int array;
  int comp;
} SortState;


/* Versions of lua_seti/lua_geti specialized for IdxT */
#define ageti(L,idt,idx)	lua_geti(L, idt, l_castU2S(idx))
#define aseti(L,idt,idx)	lua_seti(L, idt, l_castU2S(idx))


/*
** Produce a "random" 'unsigned int' to randomize pivot choice. This
** macro is used only when 'sort' detects a big imbalance in the result
** of a partition. (If you don't want/need this "randomness", ~0 is a
** good choice.)
*/
#if !defined(a_randomizePivot)
#define a_randomizePivot(L)	luaL_makeseed(L)
#endif					/* } */


/* arrays larger than 'ARRAY_RANLIMIT' may use randomized pivots */
#define ARRAY_RANLIMIT	100u


static void array_set2 (lua_State *L, const SortState *s, IdxT i, IdxT j) {
  aseti(L, s->array, i);
  aseti(L, s->array, j);
}


/*
** Return true iff value at stack index 'a' is less than the value at
** index 'b' (according to the order of the sort).
*/
static int array_sort_comp (lua_State *L, const SortState *s, int a, int b) {
  if (s->comp == 0)  /* no function? */
    return lua_compare(L, a, b, LUA_OPLT);  /* a < b */
  else {  /* function */
    int res;
    lua_pushvalue(L, s->comp);  /* push function */
    lua_pushvalue(L, a-1);  /* -1 to compensate function */
    lua_pushvalue(L, b-2);  /* -2 to compensate function and 'a' */
    lua_call(L, 2, 1);      /* call function */
    res = lua_toboolean(L, -1);  /* get result */
    lua_pop(L, 1);          /* pop result */
    return res;
  }
}


/*
** Does the partition: Pivot P is at the top of the stack.
** precondition: a[lo] <= P == a[up-1] <= a[up],
** so it only needs to do the partition from lo + 1 to up - 2.
** Pos-condition: a[lo .. i - 1] <= a[i] == P <= a[i + 1 .. up]
** returns 'i'.
*/
static IdxT array_partition (lua_State *L, const SortState *s,
                             IdxT lo, IdxT up) {
  IdxT i = lo;  /* will be incremented before first use */
  IdxT j = up - 1;  /* will be decremented before first use */
  /* loop invariant: a[lo .. i] <= P <= a[j .. up] */
  for (;;) {
    /* next loop: repeat ++i while a[i] < P */
    while ((void)ageti(L, s->array, ++i),
           array_sort_comp(L, s, -1, -2)) {
      if (l_unlikely(i == up - 1))  /* a[up - 1] < P == a[up - 1] */
        luaL_error(L, "invalid order function for sorting");
      lua_pop(L, 1);  /* remove a[i] */
    }
    /* after the loop, a[i] >= P and a[lo .. i - 1] < P  (a) */
    /* next loop: repeat --j while P < a[j] */
    while ((void)ageti(L, s->array, --j),
           array_sort_comp(L, s, -3, -1)) {
      if (l_unlikely(j < i))  /* j <= i - 1 and a[j] > P, contradicts (a) */
        luaL_error(L, "invalid order function for sorting");
      lua_pop(L, 1);  /* remove a[j] */
    }
    /* after the loop, a[j] <= P and a[j + 1 .. up] >= P */
    if (j < i) {  /* no elements out of place? */
      /* a[lo .. i - 1] <= P <= a[j + 1 .. i .. up] */
      lua_pop(L, 1);  /* pop a[j] */
      /* swap pivot (a[up - 1]) with a[i] to satisfy pos-condition */
      array_set2(L, s, up - 1, i);
      return i;
    }
    /* otherwise, swap a[i] - a[j] to restore invariant and repeat */
    array_set2(L, s, i, j);
  }
}


/*
** Choose an element in the middle (2nd-3th quarters) of [lo,up]
** "randomized" by 'rnd'
*/
static IdxT array_choosePivot (IdxT lo, IdxT up, unsigned int rnd) {
  IdxT r4 = (up - lo) / 4;  /* range/4 */
  IdxT p = (rnd ^ lo ^ up) % (r4 * 2) + (lo + r4);
  lua_assert(lo + r4 <= p && p <= up - r4);
  return p;
}


/*
** Quicksort algorithm (recursive function)
*/
static void array_auxsort (lua_State *L, const SortState *s,
                           IdxT lo, IdxT up, unsigned rnd) {
  while (lo < up) {  /* loop for tail recursion */
    IdxT p;  /* Pivot index */
    IdxT n;  /* to be used later */
    /* sort elements 'lo', 'p', and 'up' */
    ageti(L, s->array, lo);
    ageti(L, s->array, up);
    if (array_sort_comp(L, s, -1, -2))  /* a[up] < a[lo]? */
      array_set2(L, s, lo, up);  /* swap a[lo] - a[up] */
    else
      lua_pop(L, 2);  /* remove both values */
    if (up - lo == 1)  /* only 2 elements? */
      return;  /* already sorted */
    if (up - lo < ARRAY_RANLIMIT || rnd == 0)  /* small interval or no randomize? */
      p = (lo + up)/2;  /* middle element is a good pivot */
    else  /* for larger intervals, it is worth a random pivot */
      p = array_choosePivot(lo, up, rnd);
    ageti(L, s->array, p);
    ageti(L, s->array, lo);
    if (array_sort_comp(L, s, -2, -1))  /* a[p] < a[lo]? */
      array_set2(L, s, p, lo);  /* swap a[p] - a[lo] */
    else {
      lua_pop(L, 1);  /* remove a[lo] */
      ageti(L, s->array, up);
      if (array_sort_comp(L, s, -1, -2))  /* a[up] < a[p]? */
        array_set2(L, s, p, up);  /* swap a[up] - a[p] */
      else
        lua_pop(L, 2);
    }
    if (up - lo == 2)  /* only 3 elements? */
      return;  /* already sorted */
    ageti(L, s->array, p);  /* get middle element (Pivot) */
    lua_pushvalue(L, -1);  /* push Pivot */
    ageti(L, s->array, up - 1);  /* push a[up - 1] */
    array_set2(L, s, p, up - 1);  /* swap Pivot (a[p]) with a[up - 1] */
    p = array_partition(L, s, lo, up);
    /* a[lo .. p - 1] <= a[p] == P <= a[p + 1 .. up] */
    if (p - lo < up - p) {  /* lower interval is smaller? */
      array_auxsort(L, s, lo, p - 1, rnd);  /* recurse for lower interval */
      n = p - lo;  /* size of smaller interval */
      lo = p + 1;  /* tail call for [p + 1 .. up] (upper interval) */
    }
    else {
      array_auxsort(L, s, p + 1, up, rnd);  /* recurse for upper interval */
      n = up - p;  /* size of smaller interval */
      up = p - 1;  /* tail call for [lo .. p - 1]  (lower interval) */
    }
    if (lo < up && (up - lo) / 128 > n) /* partition too imbalanced? */
      rnd = a_randomizePivot(L);  /* try a new randomization */
  }  /* tail call array_auxsort(L, lo, up, rnd) */
}


LUALIB_API void luaL_arraysort (lua_State *L, int idx, int comp) {
  lua_Integer n;
  SortState s;
  s.array = lua_absindex(L, idx);
  s.comp = (comp == 0) ? 0 : lua_absindex(L, comp);
  n = array_getn(L, s.array);
  if (n > 1) {  /* non-trivial interval? */
    if (n >= INT_MAX)
      luaL_error(L, "array too big");
    if (s.comp != 0)
      luaL_checktype(L, s.comp, LUA_TFUNCTION);
    array_auxsort(L, &s, 0, (IdxT)n - 1, 0);
  }
}


static int asort (lua_State *L) {
  luaL_arraysort(L, 1, lua_isnoneornil(L, 2) ? 0 : 2);
  return 0;
}

/* }====================================================== */


static const luaL_Reg arraylib[] = {
  {"concat", aconcat},
  {"insert", ainsert},
  {"last", alast},
  {"move", amove},
  {"create", array_create},
  {"pack", apack},
  {"pop", apop},
  {"push", apush},
  {"remove", aremove},
  {"resize", array_resize},
  {"sort", asort},
  {"unpack", aunpack},
  {NULL, NULL}
};


static void createarraymetatable (lua_State *L) {
  /* metatable for all arrays, with methods in the array library */
  lua_newtable(L);
  lua_createarray(L, 0);  /* dummy array */
  lua_pushvalue(L, -2);
  lua_setmetatable(L, -2);
  lua_pop(L, 1);  /* pop dummy array */
  lua_pushvalue(L, -2);  /* get array library */
  lua_setfield(L, -2, "__index");
  lua_pushcfunction(L, array_tostring);
  lua_setfield(L, -2, "__tostring");
  lua_pushcfunction(L, array_cmp);
  lua_setfield(L, -2, "__cmp");
  lua_pop(L, 1);  /* pop metatable */
}


LUAMOD_API int luaopen_array (lua_State *L) {
  luaL_newlib(L, arraylib);
  createarraymetatable(L);
  return 1;
}
