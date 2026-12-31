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
** Stable array sort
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
  IdxT *order;
} SortState;


/* Versions of lua_seti/lua_geti specialized for IdxT */
#define ageti(L,idt,idx)	lua_geti(L, idt, l_castU2S(idx))
#define aseti(L,idt,idx)	lua_seti(L, idt, l_castU2S(idx))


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


/* Compare values without changing the array being sorted. */
static int array_sort_less (lua_State *L, const SortState *s,
                            IdxT a, IdxT b) {
  int res;
  ageti(L, s->array, a);
  ageti(L, s->array, b);
  res = array_sort_comp(L, s, -2, -1);
  lua_pop(L, 2);
  return res;
}


/* Break ties by original index, using only one value comparison. */
static int array_sort_before (lua_State *L, const SortState *s,
                              IdxT a, IdxT b) {
  if (a == b)
    return 0;
  if (a < b)
    return !array_sort_less(L, s, b, a);
  else
    return array_sort_less(L, s, a, b);
}


/*
** Sort a small interval of indices.
*/
static void array_insertsort (lua_State *L, const SortState *s,
                              IdxT lo, IdxT up) {
  IdxT i;
  for (i = lo + 1; i < up; i++) {
    IdxT j = i;
    IdxT key = s->order[i];
    while (j > lo && array_sort_before(L, s, key, s->order[j - 1])) {
      s->order[j] = s->order[j - 1];
      j--;
    }
    s->order[j] = key;
  }
}


/* Restore the heap property below 'root' in [lo, up). */
static void array_sift (lua_State *L, const SortState *s,
                        IdxT lo, IdxT root, IdxT up) {
  IdxT value = s->order[lo + root];
  while (root < up / 2) {
    IdxT child = root * 2 + 1;
    if (child + 1 < up &&
        array_sort_before(L, s, s->order[lo + child],
                              s->order[lo + child + 1]))
      child++;
    if (!array_sort_before(L, s, value, s->order[lo + child]))
      break;
    s->order[lo + root] = s->order[lo + child];
    root = child;
  }
  s->order[lo + root] = value;
}


/* Fallback gives a worst-case O(n log n) bound. */
static void array_heapsort (lua_State *L, const SortState *s,
                            IdxT lo, IdxT up) {
  IdxT n = up - lo;
  IdxT i;
  for (i = n / 2; i > 0; i--)
    array_sift(L, s, lo, i - 1, n);
  for (i = n - 1; i > 0; i--) {
    IdxT value = s->order[lo];
    s->order[lo] = s->order[lo + i];
    s->order[lo + i] = value;
    array_sift(L, s, lo, 0, i);
  }
}


/* Return the median of three original indices. */
static IdxT array_median (lua_State *L, const SortState *s,
                          IdxT a, IdxT b, IdxT c) {
  if (array_sort_before(L, s, a, b)) {
    if (array_sort_before(L, s, b, c)) return b;
    return array_sort_before(L, s, a, c) ? c : a;
  }
  else {
    if (array_sort_before(L, s, a, c)) return a;
    return array_sort_before(L, s, b, c) ? c : b;
  }
}


/* Sort the smaller partition first to keep the C stack bounded. */
static void array_auxsort (lua_State *L, const SortState *s,
                           IdxT lo, IdxT up, int depth) {
  while (up - lo > 16) {
    IdxT i, j, pivot;
    if (depth == 0) {
      array_heapsort(L, s, lo, up);
      return;
    }
    depth--;
    pivot = array_median(L, s, s->order[lo],
                         s->order[lo + (up - lo) / 2], s->order[up - 1]);
    i = lo;
    j = up - 1;
    for (;;) {
      while (array_sort_before(L, s, s->order[i], pivot)) i++;
      while (array_sort_before(L, s, pivot, s->order[j])) j--;
      if (i >= j) break;
      {
        IdxT value = s->order[i];
        s->order[i] = s->order[j];
        s->order[j] = value;
      }
      i++;
      j--;
    }
    if (j + 1 - lo < up - (j + 1)) {
      array_auxsort(L, s, lo, j + 1, depth);
      lo = j + 1;
    }
    else {
      array_auxsort(L, s, j + 1, up, depth);
      up = j + 1;
    }
  }
  array_insertsort(L, s, lo, up);
}


/* Apply destination-to-source indices by cycles after all comparisons. */
static void array_permute (lua_State *L, const SortState *s, IdxT n) {
  IdxT start;
  for (start = 0; start < n; start++) {
    IdxT cur = start;
    if (s->order[start] == start)
      continue;
    ageti(L, s->array, start);  /* save the first value */
    while (s->order[cur] != start) {
      IdxT next = s->order[cur];
      ageti(L, s->array, next);
      aseti(L, s->array, cur);
      s->order[cur] = cur;  /* mark this position as done */
      cur = next;
    }
    lua_pushvalue(L, -1);
    aseti(L, s->array, cur);
    s->order[cur] = cur;
    lua_pop(L, 1);
  }
}


/* A strictly descending array has no equal elements to reorder. */
static void array_reverse (lua_State *L, int array, IdxT n) {
  IdxT lo = 0;
  IdxT up = n - 1;
  while (lo < up) {
    ageti(L, array, lo);
    ageti(L, array, up);
    aseti(L, array, lo);
    aseti(L, array, up);
    lo++;
    up--;
  }
}


LUALIB_API void luaL_arraysort (lua_State *L, int idx, int comp) {
  lua_Integer n;
  SortState s;
  s.array = lua_absindex(L, idx);
  s.comp = (comp == 0) ? 0 : lua_absindex(L, comp);
  n = array_getn(L, s.array);
  if (n > 1) {  /* non-trivial interval? */
    IdxT i;
    size_t count;
    if (n >= INT_MAX)
      luaL_error(L, "array too big");
    if (s.comp != 0)
      luaL_checktype(L, s.comp, LUA_TFUNCTION);
    if (s.comp != 0 && array_sort_less(L, &s, 0, 0))
      luaL_error(L, "invalid order function for sorting");
    for (i = 1; i < (IdxT)n; i++) {
      if (array_sort_less(L, &s, i, i - 1))
        break;
    }
    if (i == (IdxT)n) {  /* already ordered? */
      if (array_getn(L, s.array) != n)
        luaL_error(L, "array length changed during sorting");
      return;
    }
    if (i == 1) {  /* could be strictly descending? */
      for (i = 2; i < (IdxT)n; i++) {
        if (!array_sort_less(L, &s, i, i - 1))
          break;
      }
      if (i == (IdxT)n) {
        if (array_getn(L, s.array) != n)
          luaL_error(L, "array length changed during sorting");
        array_reverse(L, s.array, (IdxT)n);
        return;
      }
    }
    count = cast_sizet(n);
    if (count > MAX_SIZET / sizeof(IdxT))
      luaL_error(L, "array too big");
    /* Keep the array unchanged until sorting its indices succeeds. */
    s.order = cast(IdxT *, lua_newuserdatauv(L,
                         count * sizeof(IdxT), 0));
    for (i = 0; i < (IdxT)n; i++)
      s.order[i] = i;
    {
      int depth = 0;
      for (i = (IdxT)n; i > 1; i /= 2) depth += 2;
      array_auxsort(L, &s, 0, (IdxT)n, depth);
    }
    if (array_getn(L, s.array) != n)
      luaL_error(L, "array length changed during sorting");
    array_permute(L, &s, (IdxT)n);
    lua_pop(L, 1);  /* remove index buffer */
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
