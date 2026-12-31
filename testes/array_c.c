/* C API regression test for array operations. */
#include <assert.h>
#include <stdio.h>

#include "lua.h"
#include "lauxlib.h"


static int greater (lua_State *L) {
  lua_pushboolean(L, lua_tointeger(L, 1) > lua_tointeger(L, 2));
  return 1;
}


int main (void) {
  lua_State *L = luaL_newstate();
  assert(L != NULL);

  lua_createarray(L, 3);  /* three holes */
  lua_pushinteger(L, 3);
  lua_seti(L, 1, 0);
  lua_pushinteger(L, 1);
  lua_seti(L, 1, 2);
  lua_pushinteger(L, 2);
  luaL_arrayinsert(L, -2, 1);  /* [3, 2, null, 1] */
  assert(lua_gettop(L) == 1 && lua_rawlen(L, 1) == 4);
  lua_geti(L, 1, 2);
  assert(lua_isnil(L, -1));
  lua_pop(L, 1);

  luaL_arrayremove(L, -1, 2);  /* remove a hole */
  assert(lua_isnil(L, -1) && lua_rawlen(L, 1) == 3);
  lua_pop(L, 1);
  luaL_arraysort(L, -1, 0);
  lua_geti(L, 1, 0);
  assert(lua_tointeger(L, -1) == 1);
  lua_pop(L, 1);

  lua_pushcfunction(L, greater);
  luaL_arraysort(L, -2, -1);
  assert(lua_gettop(L) == 2);
  lua_geti(L, 1, 0);
  assert(lua_tointeger(L, -1) == 3);
  lua_pop(L, 2);  /* result and comparator */

  luaL_arraymove(L, 1, 0, 1, 1, 1);  /* overlapping copy */
  lua_geti(L, 1, 1);
  assert(lua_tointeger(L, -1) == 3);
  lua_pop(L, 1);
  lua_createarray(L, 0);
  luaL_arraymove(L, 1, 0, 2, 1, 2);
  assert(lua_rawlen(L, 2) == 4);
  lua_geti(L, 2, 0);
  assert(lua_isnil(L, -1));
  lua_pop(L, 1);
  lua_geti(L, 2, 1);
  assert(lua_tointeger(L, -1) == 3);
  lua_pop(L, 1);

  lua_createarray(L, 0);
  luaL_arrayremove(L, -1, -1);
  assert(lua_isnil(L, -1) && lua_rawlen(L, -2) == 0);
  lua_pop(L, 1);

  luaL_arraylast(L, -1);
  assert(lua_isnil(L, -1) && lua_rawlen(L, -2) == 0);
  lua_pop(L, 1);
  luaL_arraypop(L, -1);
  assert(lua_isnil(L, -1) && lua_rawlen(L, -2) == 0);
  lua_pop(L, 1);
  lua_pushinteger(L, 7);
  luaL_arraypush(L, -2);
  assert(lua_gettop(L) == 3 && lua_rawlen(L, -1) == 1);
  luaL_arraylast(L, -1);
  assert(lua_tointeger(L, -1) == 7 && lua_rawlen(L, -2) == 1);
  lua_pop(L, 1);
  luaL_arraypop(L, -1);
  assert(lua_tointeger(L, -1) == 7 && lua_rawlen(L, -2) == 0);
  lua_pop(L, 1);
  lua_pushnil(L);
  luaL_arraypush(L, -2);
  assert(lua_rawlen(L, -1) == 1);
  luaL_arraylast(L, -1);
  assert(lua_isnil(L, -1));
  lua_pop(L, 1);
  luaL_arraypop(L, -1);
  assert(lua_isnil(L, -1) && lua_rawlen(L, -2) == 0);
  lua_pop(L, 1);

  lua_close(L);
  puts("array C API tests OK");
  return 0;
}
