/*
** $Id: larray.h $
** Lua arrays
** See Copyright Notice in lua.h
*/

#ifndef larray_h
#define larray_h

#include "lobject.h"

LUAI_FUNC Array *luaA_new (lua_State *L);
LUAI_FUNC void luaA_resize (lua_State *L, Array *a, lua_Unsigned n);
LUAI_FUNC lu_byte luaA_get (lua_State *L, Array *a, const TValue *key,
                           TValue *res);
LUAI_FUNC lu_byte luaA_geti (lua_State *L, Array *a, lua_Integer key,
                            TValue *res);
LUAI_FUNC void luaA_set (lua_State *L, Array *a, const TValue *key,
                        const TValue *value);
LUAI_FUNC void luaA_seti (lua_State *L, Array *a, lua_Integer key,
                         const TValue *value);
LUAI_FUNC void luaA_free (lua_State *L, Array *a);
LUAI_FUNC lu_mem luaA_size (Array *a);

#endif
