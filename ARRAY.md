# Array type

This fork stores every table key in the hash part. It also adds a separate
`array` value type with contiguous, dynamically sized storage.

```lua
local values = [1, null, 3] -- array of length 3 with a hole at index 1
local function capture(...) { return [...] }
local args = capture(1, null, 3, null) -- length 4, trailing hole retained

local a = array.create(2)    -- length 2, both positions are holes
a[0] = "first"
a[3] = "fourth"            -- grows to length 4; a[2] is null
print(type(a), #a, a[3])    -- array  4  fourth
array.resize(a, 1)          -- truncates to length 1

array.insert(a, 0, "new")  -- shifts elements and grows the array
array.remove(a, 0)         -- shifts elements and shrinks the array
```

Array indices start at 0, so a length-`n` array has indices `0` through
`n - 1`. Writes require a non-negative integer, including a
floating point value exactly equal to an integer. Reading an absent index
returns `null`. An array can contain holes (`null`) at any position within its
length; `array.create(n)` creates `n` holes. Assigning `null` does not shorten
the array; use `array.resize(a, n)` to change its length explicitly. `pairs` visits every
index, including those with `null` values. `ipairs` stops at the first `null`
entry, as it does for tables.

Array literals use brackets: `[]`, `[1, 2, 3]`, and `[1, null, 3]`.
The final expression may return multiple values, so `[...]` captures all
varargs of a vararg function, including trailing `null` values. Braces still
create tables. For nested arrays, separate adjacent opening brackets with
spaces (`[ [1, 2] ]`), because `[[` begins a Lua long string.

The array library also provides `insert`, `remove`, `move`, `concat`, `pack`,
`unpack`, and `sort` with the same argument order as the corresponding table
functions, but positions are zero-based. `array.pack(...)` uses the array length to retain trailing `null`
values. `array.remove` changes the length even when the removed element is
`null`. These functions require arrays. The `table` library now exposes only
`table.create`.

The C API adds `LUA_TARRAY`, `lua_createarray`, `lua_arrayresize`, and
`lua_isarray`. Integer `lua_geti`, `lua_seti`, `lua_rawgeti`, and
`lua_rawseti` work with arrays. `lua_rawlen` reports the array length.

The single-file build supports ANSI C with `-std=c89 -DLUA_USE_C89`.
Run `testes/array.lua` with the resulting interpreter for a focused check.
