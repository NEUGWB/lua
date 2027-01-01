# Luma array type

Luma stores every table key in the hash part. It also adds a separate
`array` value type with contiguous, dynamically sized storage.

```luma
local values = [1, nil, 3] -- array of length 3 with a hole at index 1
local fun capture(...) { return [...] }
local args = capture(1, nil, 3, nil) -- length 4, trailing hole retained

local a = array.create(2)    -- length 2, both positions are holes
a[0] = "first"
array.resize(a, 4)          -- explicitly grows; a[2] is nil
a[3] = "fourth"
print(type(a), #a, a[3])    -- array  4  fourth
array.resize(a, 1)          -- truncates to length 1

array.insert(a, 0, "new")  -- shifts elements and grows the array
array.remove(a, 0)         -- shifts elements and shrinks the array
a:insert(0, "new")        -- method syntax works too
a:push("last")             -- append at index #a
print(a:last())            -- read the final slot without changing length
a:pop()                    -- remove and return the final slot
a:sort()                  -- same as array.sort(a)
```

Array indices start at 0, so a length-`n` array has indices `0` through
`n - 1`. Integer reads and writes outside this range raise an error, even if
the array has enough allocated capacity. Writes require an integer, including
a floating point value exactly equal to an integer. An array can contain
holes (`nil`) at any position within its
length; `array.create(n)` creates `n` holes. Assigning `nil` does not shorten
the array; use `array.resize(a, n)` to change its length explicitly. Direct
iteration visits every index, including holes: `for (index, value in a)`
yields the zero-based index and its value. Empty positions have
`value == nil`. A single variable receives the index.

Array literals use brackets: `[]`, `[1, 2, 3]`, and `[1, nil, 3]`.
The final expression may return multiple values, so `[...]` captures all
varargs of a vararg function, including trailing `nil` values. Braces still
create tables. Nested arrays can use adjacent brackets: `[[1]]` is an array
containing an array. Long strings use triple single or double quotes.

Arrays support lexicographic ordering with `<`, `<=`, `>`, and `>=` through
their type's `__cmp` metamethod. Elements are compared from index 0; the
first difference decides the result, and an equal prefix makes the shorter
array smaller. A hole (`nil`) sorts before any non-hole value. Element order
uses the normal comparison rules, including an element's `__cmp`; elements
without an order raise an error. Array `==` remains identity comparison.

For example:

```luma
local a = '''raw \n text'''
local b = """multi
line"""
```

They do not interpret escapes; an initial newline is skipped and other
newlines are normalized to `\n`. Long comments use the same delimiters after
`--`, for example `--"""comment"""` or `--'''comment'''`. Bracketed long
comments such as `--[[comment]]` and `--[=[comment]=]` also remain valid.

`array.insert(a, pos, value)` inserts before `pos` and requires all three
arguments; `pos` may be any integer in `[0, #a]`. Use `array.push(a, value)`
to append instead of the former two-argument `array.insert(a, value)` form.
`array.pop(a)` removes and returns the last slot; `array.last(a)` reads it
without changing the array. Both raise an error on an empty array. Pushing or
inserting `nil` still grows the length by one and creates a hole.

`array.find(a, value)` and `array.findif(a, predicate)` return the first
matching zero-based index, or `nil` if there is no match. `find` uses normal
`==` comparison, including `__eq`; `findif` calls `predicate(value)`
from left to right. Holes are included, so `a:find(nil)` can find a hole.
`array.remove(a, pos)` still removes by index. `array.removeif(a, predicate)`
removes only the first match and returns the removed value and its index; on
no match it returns `nil, nil`. The index distinguishes a removed hole from
no match. A predicate must not change the array length during the search.
These operations are also available as `a:find(value)`, `a:findif(predicate)`,
and `a:removeif(predicate)`.

The array library also provides `remove`, `move`, `concat`, `pack`, `unpack`,
and `sort` with the same argument order as the corresponding table functions,
but positions are zero-based. `array.pack(...)` uses the array length to retain
trailing `nil` values. `array.remove` changes the length even when the removed
element is `nil`. These functions require arrays. The `table` library now
exposes only `table.create`.

`array.sort` is stable: elements that compare equal retain their original
order. It sorts indices first and rearranges array elements only after all
comparisons succeed. Ordered and strictly descending arrays use no temporary
storage; other inputs use at most `n + floor(n / 2)` temporary indices for an
array of length `n` (usually 6 bytes per element). With a comparator that does
not mutate the input, a comparison error leaves the array unchanged. Changing
the array length during comparison is an error.

As with string methods, an array type metatable has `__index = array`, so
`a:sort()`, `a:insert(pos, value)`, `a:push(value)`, and the other array
operations can be called as methods. `array.create` and `array.pack` remain
constructors and are best called on the library. In-range holes read as
`nil`; out-of-range integer reads raise an error. Method lookup does not
create array fields.
`tostring(a)` shows a bracketed representation such as `[1, "x", nil]`.
Nested arrays are formatted recursively; a cycle appears as `<cycle>` and
nesting beyond 32 levels as `<depth limit>`. Other element types use their
normal `tostring` behavior, so this representation is for display, not
guaranteed to be valid Luma source.

## C API

The public C API can create and operate on arrays directly. Include `lua.h`
for `LUA_TARRAY`, `lua_isarray`, `lua_createarray`, and `lua_arrayresize`.
Include `lauxlib.h` for `luaL_arrayinsert`, `luaL_arrayremove`,
`luaL_arraypush`, `luaL_arraypop`, `luaL_arraylast`, `luaL_arraymove`, and
`luaL_arraysort`.
Integer `lua_geti`, `lua_seti`, `lua_rawgeti`, and `lua_rawseti` accept arrays;
`lua_rawlen` reports their length.

```c
#include "lua.h"
#include "lauxlib.h"

static int make_sample (lua_State *L) {
  lua_createarray(L, 3);     /* pushes [nil, nil, nil] */
  lua_pushinteger(L, 42);
  lua_seti(L, -2, 0);        /* pops 42; slot 0 is now 42 */
  lua_pushstring(L, "last");
  lua_rawseti(L, -2, 2);     /* pops string; slot 2 is now "last" */
  return 1;                 /* return the array on top of the stack */
}

static int first_item (lua_State *L) {
  luaL_checktype(L, 1, LUA_TARRAY);
  lua_geti(L, 1, 0);        /* pushes slot 0, including nil if it is a hole */
  return 1;
}

static int edit_sample (lua_State *L) {
  luaL_checktype(L, 1, LUA_TARRAY);
  lua_pushinteger(L, 42);
  luaL_arrayinsert(L, 1, 0);  /* consumes 42, shifts slots, grows length */
  luaL_arrayremove(L, 1, 1);  /* pushes removed value, even if nil */
  lua_pop(L, 1);
  lua_arrayresize(L, 1, 4);
  luaL_arraymove(L, 1, 0, 1, 2, 1);  /* copy [0..1] to [2..3] */
  return 0;
}
```

`lua_createarray(L, n)` pushes an array of length `n` filled with holes.
Indices are `0` through `n - 1`. Reads and writes outside that range raise
an error; they never grow the array. Writing a nil value leaves a hole without
shortening the array. Use `lua_arrayresize(L,
idx, n)` to grow or shrink it explicitly; growing adds holes and shrinking
discards the removed values. The array stays at the same stack index.

Both get functions push a value and return its type. An in-range hole returns
`LUA_TNIL`; an out-of-range integer index raises an error. Both set functions
pop the value and reject out-of-range indices.
`lua_next` visits every array index in order, including holes with nil values.
As in the rest of the C API, the array's **stack index** is separate from its
zero-based **element index**: a C function's first argument is stack index 1.
The source keyword `nil` is still represented by `LUA_TNIL` and
`lua_pushnil` in C.

`luaL_arrayinsert(L, idx, pos)` consumes the value on top of the stack and
inserts it at `pos` in `[0, length]`. It shifts later slots, including holes,
and increases the length by one. Keep the array in a stack slot below the
value being inserted. `luaL_arraypush(L, idx)` has the same stack effect but
always appends at `length`. `luaL_arrayremove(L, idx, pos)` removes a slot in
`[0, length - 1]`, shifts later slots left, shortens the array, and pushes the
removed value. On an empty array, `remove`, `pop`, and `last` all raise an
error; an in-range hole still yields nil. `luaL_arraypop(L, idx)` removes the
last slot and pushes it. `luaL_arraylast(L, idx)` pushes the last slot without
changing the array.

`luaL_arraymove(L, fromidx, f, e, t, toidx)` copies the inclusive range
`[f, e]` from one array to another starting at `t`. It handles overlapping
ranges and holes, and leaves the stack unchanged. The entire source and
destination ranges must already be within their arrays' lengths; use
`lua_arrayresize` first when needed. If `e < f`, it copies nothing. Both
`fromidx` and `toidx` must be array stack indices.

`luaL_arraysort(L, idx, comp)` sorts in place and leaves the stack unchanged.
Pass `0` for `comp` to use the default `<` order, or pass the stack index of
a Lua comparison function. It is stable and has the same behavior for holes
and invalid comparison functions as `array.sort`. These auxiliary functions raise
Lua errors for invalid positions or types, so call them within a protected Lua
call when input may be invalid.

The single-file build supports ANSI C with `-std=c89 -DLUA_USE_C89`.
Run `testes_new/array.luma` with the resulting interpreter for a focused check.
`testes/array_c.c` exercises the C operations using an ANSI C build.
