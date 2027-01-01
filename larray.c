/*
** $Id: larray.c $
** Lua arrays
** See Copyright Notice in lua.h
*/

#define larray_c
#define LUA_CORE

#include "lprefix.h"


#include "lua.h"
#include "larray.h"
#include "ldebug.h"
#include "lgc.h"
#include "lmem.h"
#include "lobject.h"
#include "lstate.h"
#include "lvm.h"


Array *luaA_new (lua_State *L) {
  GCObject *o = luaC_newobj(L, LUA_VARRAY, sizeof(Array));
  Array *a = gco2a(o);
  a->len = 0;
  a->size = 0;
  a->values = NULL;
  return a;
}


void luaA_resize (lua_State *L, Array *a, lua_Unsigned n) {
  lua_Unsigned i;
  lua_Unsigned size = a->size;
  if (n > cast(lua_Unsigned, LUA_MAXINTEGER) ||
      n > MAX_SIZET / sizeof(TValue))
    luaG_runerror(L, "array overflow");
  if (n > size) {
    lua_Unsigned newsize = (size < 4) ? 4 : size;
    while (newsize < n) {
      if (newsize > cast(lua_Unsigned, LUA_MAXINTEGER) / 2 ||
          newsize > MAX_SIZET / (2 * sizeof(TValue))) {
        newsize = n;
        break;
      }
      newsize *= 2;
    }
    a->values = luaM_reallocvector(L, a->values, size, newsize, TValue);
    a->size = newsize;
  }
  for (i = a->len; i < n; i++)
    setnilvalue(&a->values[i]);
  for (i = n; i < a->len; i++)
    setnilvalue(&a->values[i]);
  a->len = n;
}


lu_byte luaA_geti (lua_State *L, Array *a, lua_Integer key, TValue *res) {
  if (key < 0 || l_castS2U(key) >= a->len)
    luaG_runerror(L, "array index out of bounds");
  setobj(L, res, &a->values[key]);
  return ttypetag(res);
}


lu_byte luaA_get (lua_State *L, Array *a, const TValue *key, TValue *res) {
  lua_Integer i;
  if (ttisinteger(key))
    return luaA_geti(L, a, ivalue(key), res);
  if (ttisfloat(key) && luaV_flttointeger(fltvalue(key), &i, F2Ieq))
    return luaA_geti(L, a, i, res);
  return LUA_VEMPTY;  /* no element; string keys can name array methods */
}


void luaA_seti (lua_State *L, Array *a, lua_Integer key,
                const TValue *value) {
  if (key < 0 || l_castS2U(key) >= a->len)
    luaG_runerror(L, "array index out of bounds");
  setobj(L, &a->values[key], value);
  luaC_barrierback(L, obj2gco(a), value);
}


void luaA_set (lua_State *L, Array *a, const TValue *key,
               const TValue *value) {
  lua_Integer i;
  if (ttisinteger(key))
    i = ivalue(key);
  else if (ttisfloat(key) &&
           luaV_flttointeger(fltvalue(key), &i, F2Ieq)) {
    /* use the integral value */
  }
  else
    luaG_runerror(L, "array index must be a non-negative integer");
  luaA_seti(L, a, i, value);
}


lu_mem luaA_size (Array *a) {
  return sizeof(Array) + a->size * sizeof(TValue);
}


void luaA_free (lua_State *L, Array *a) {
  luaM_freearray(L, a->values, a->size);
  luaM_free(L, a);
}
