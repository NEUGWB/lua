/* C API regression test for nullable table values. */
#include <assert.h>

#include "lua.h"
#include "lauxlib.h"


int main (void) {
  lua_State *L = luaL_newstate();
  assert(L != NULL);
  lua_createtable(L, 0, 0);

  lua_pushstring(L, "key");
  lua_pushnil(L);
  lua_rawset(L, 1);
  assert(lua_gettop(L) == 1);

  lua_pushstring(L, "key");
  assert(lua_rawhas(L, 1));
  assert(lua_gettop(L) == 1);
  lua_pushstring(L, "missing");
  assert(!lua_rawhas(L, 1));

  lua_pushstring(L, "key");
  assert(lua_rawget(L, 1) == LUA_TNIL);
  lua_pop(L, 1);

  lua_pushstring(L, "key");
  assert(lua_rawdelete(L, 1));
  lua_pushstring(L, "key");
  assert(!lua_rawhas(L, 1));
  lua_pushstring(L, "key");
  assert(!lua_rawdelete(L, 1));

  lua_pushinteger(L, 1);
  lua_pushnil(L);
  lua_rawset(L, 1);
  lua_pushnumber(L, 1.0);
  assert(lua_rawhas(L, 1));
  lua_pushnumber(L, 1.0);
  assert(lua_rawdelete(L, 1));
  lua_pushinteger(L, 1);
  assert(!lua_rawhas(L, 1));

  assert(lua_gettop(L) == 1);
  lua_close(L);
  return 0;
}
