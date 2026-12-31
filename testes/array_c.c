/* C API regression test for array operations. */
#include <assert.h>
#include <stdio.h>

#include "lua.h"
#include "lauxlib.h"


static int greater (lua_State *L) {
  lua_pushboolean(L, lua_tointeger(L, 1) > lua_tointeger(L, 2));
  return 1;
}


static int read_past_end (lua_State *L) {
  lua_geti(L, 1, 3);
  return 1;
}


static int write_past_end (lua_State *L) {
  lua_pushinteger(L, 9);
  lua_seti(L, 1, 3);
  return 0;
}


static int raw_read_past_end (lua_State *L) {
  lua_rawgeti(L, 1, 3);
  return 1;
}


static int raw_write_past_end (lua_State *L) {
  lua_pushinteger(L, 9);
  lua_rawseti(L, 1, 3);
  return 0;
}


static int remove_empty (lua_State *L) {
  luaL_arrayremove(L, 1, -1);
  return 1;
}


static int pop_empty (lua_State *L) {
  luaL_arraypop(L, 1);
  return 1;
}


static int last_empty (lua_State *L) {
  luaL_arraylast(L, 1);
  return 1;
}


static int move_past_end (lua_State *L) {
  luaL_arraymove(L, 1, 0, 0, 3, 1);
  return 0;
}


static void expect_error (lua_State *L, lua_CFunction f, int idx) {
  idx = lua_absindex(L, idx);
  lua_pushcfunction(L, f);
  lua_pushvalue(L, idx);
  assert(lua_pcall(L, 1, 0, 0) != LUA_OK);
  lua_pop(L, 1);
}


int main (void) {
  lua_State *L = luaL_newstate();
  assert(L != NULL);

  lua_createarray(L, 3);  /* three holes */
  lua_pushinteger(L, 3);
  lua_seti(L, 1, 0);
  lua_pushinteger(L, 1);
  lua_seti(L, 1, 2);
  expect_error(L, read_past_end, 1);
  expect_error(L, write_past_end, 1);
  expect_error(L, raw_read_past_end, 1);
  expect_error(L, raw_write_past_end, 1);
  expect_error(L, move_past_end, 1);
  assert(lua_rawlen(L, 1) == 3);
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
  lua_createarray(L, 4);
  luaL_arraymove(L, 1, 0, 2, 1, 2);
  assert(lua_rawlen(L, 2) == 4);
  lua_geti(L, 2, 0);
  assert(lua_isnil(L, -1));
  lua_pop(L, 1);
  lua_geti(L, 2, 1);
  assert(lua_tointeger(L, -1) == 3);
  lua_pop(L, 1);

  lua_createarray(L, 0);
  expect_error(L, remove_empty, -1);
  expect_error(L, pop_empty, -1);
  expect_error(L, last_empty, -1);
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
