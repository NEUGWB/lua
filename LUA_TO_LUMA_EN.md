# Luma Quick Start for Lua Users

[Chinese version](LUA_TO_LUMA.md)

Luma is based on Lua 5.5.1, but its source syntax is no longer compatible with
Lua. Much of the runtime and C API remains familiar. The main differences are
a separate `array` type, zero-based positions, and explicit control over
global writes. Existing Lua files need to be adapted and saved as `.luma`;
renaming them alone is not enough.

## Build and run

From the repository root:

```sh
make
./luma example.luma
```

On Windows, run `luma.exe example.luma`. For a single-file ANSI C89 build,
use `gcc -O2 -std=c89 -DLUA_USE_C89 -o luma onelua.c -lm`. `require` looks for
`.luma` files by default. Its search-path environment variable is `LUMA_PATH`
(or the versioned `LUMA_PATH_0_1`), not `LUA_PATH`. C modules use `LUMA_CPATH`
and `LUMA_CPATH_0_1`; startup code uses `LUMA_INIT` and `LUMA_INIT_0_1`.

## Syntax at a glance

| Lua | Luma | Note |
| --- | --- | --- |
| `a ~= b` | `a != b` | The old spelling is not accepted. |
| `a ^ b` (power) | `a ** b` | `^` is now bitwise XOR. |
| `a ~ b` (bitwise XOR) | `a ^ b` | Unary `~` still means bitwise NOT. |
| `function f(x) ... end` | `fun f(x) { ... }` | Anonymous, local, and method functions also use `fun`. |
| `if x then ... elseif y then ... else ... end` | `if (x) { ... } elseif (y) { ... } else { ... }` | Parentheses and braces are required. |
| `while x do ... end` | `while (x) { ... }` | Parentheses and braces are required. |
| `for i = 1, 3 do ... end` | `for (i = [1, 3]) { ... }` | Brackets preserve Lua's inclusive endpoint; `for (i = 1, 3)` excludes 3. |
| `for i = 5, 0, -2 do ... end` | `for (i = [5, 0, -2]) { ... }` | The step goes inside the brackets; this visits 5, 3, 1. |
| `for k, v in pairs(t) do ... end` | `for (k, v in t) { ... }` | Direct table iteration yields key, then value. |
| `for i, v in ipairs(a) do ... end` | `for (i, v in a) { ... }` | Array indices start at zero, and iteration includes holes. |
| `do ... end` | `do { ... }` | Scoped block. |
| `repeat ... until cond` | `repeat { ... }` | Now unconditional; exit with `if (cond) { break }`. |
| No `continue` | `continue` | Works in `for`, `while`, and `repeat`. |
| No arrow function | `x => x * 2`, `(x, y) => x + y` | One-expression function with an implicit return. |
| No compound assignment | `x += 1`, `t.x **= 2` | Arithmetic and bitwise operators are supported; comparison operators are not. |

`nil` is again the empty-value keyword, as in Lua. `null` is an ordinary name.

The plain numeric loop is half-open: `for (i = 0, #a) { ... }` visits every
index of an array `a`. The bracketed form is inclusive, so
`for (i = [0, #a - 1]) { ... }` visits the same indices. For a positive step,
iteration continues while `i < end` or `i <= end`, respectively; negative
steps use `>` or `>=`. An inclusive endpoint is visited only when the step
reaches it. A zero step is an error. There is no built-in `range()` iterator;
use a numeric `for` for integer ranges.

`and`, `or`, and `not` still work; `&&`, `||`, and `!` are alternative
spellings. Short-circuiting and return-value rules remain Lua-like. Long
strings use `'''...'''` or `"""..."""`. Long comments can use
`--'''...'''` or `--"""..."""`; the old `--[[...]]` long-comment form still
works. Bracketed long strings such as `[[text]]` are gone; `[[1]]` is now a
nested array literal. See [SYNTAX.md](SYNTAX.md) for the full syntax changes.

For custom ordering, replace `__lt` and `__le` with `__cmp(a, b)`. Return a
negative number when `a < b`, zero when their order is equal, and a positive
number when `a > b`; a non-number or NaN is an error. `__eq` remains
independent for `==` and `!=`.

## Tables, arrays, and zero-based positions

Lua tables commonly serve as both maps and sequences. Luma separates them:

| Use | Lua | Luma |
| --- | --- | --- |
| Map | `{name = "Ada"}` | `{name = "Ada"}`; tables have only a hash part. |
| Sequence | `{10, 20, 30}` | `[10, 20, 30]`, whose type is `array`. |
| Sequence indices | `1` through `#t` | `0` through `#a - 1`. |
| Sequence operations | `table.insert/remove/sort/concat/unpack` | `array.insert/remove/sort/concat/unpack`, plus `push/pop/last/create/resize/move/pack/find/findif/removeif`. |
| Preserve trailing nil arguments | `table.pack(...)` | `array.pack(...)` or `[...]` inside a vararg function. |

`{10, 20, 30}` is **still a table** in Luma. Its list fields still start at
key `1`; it does not become an array automatically. When migrating code that
needs sequence semantics, switch to brackets and review every position
argument and returned position. `table.create(n)` reserves hash capacity; it
does not create a sequence of length `n`. The `table` library no longer
provides sequence functions such as `insert` or `sort`, or `table.pack`.

`array.find(a, value)` and `array.findif(a, predicate)` return the first
matching zero-based index, or `nil` when absent. The predicate receives only
the value, and holes participate in the search. Existing
`array.remove(a, pos)` still removes by index; `array.removeif(a, predicate)`
removes only the first match and returns its value and index, or `nil, nil`.

Tables can store `nil`: `t[k] = nil` no longer deletes a key. Use
`table.has(t, k)` to distinguish a present `nil` from an absent key, and
`table.delete(t, k)` to remove one. Both bypass `__index` and `__newindex`;
`delete` returns whether it removed a key. Iteration includes nil-valued
entries, and integer keys with nil values count when finding the `#t`
boundary.

```luma
local t = {x = nil}
assert(table.has(t, "x") and not table.has(t, "y"))
assert(table.delete(t, "x") and not table.has(t, "x"))
```

For C hosts, `lua_rawhas(L, idx)` and `lua_rawdelete(L, idx)` consume a key
from the stack and return whether it existed or was deleted. They accept
tables only and do not invoke metamethods. Code that cleared a table (also
`_G` or `package.loaded`) by assigning `nil` should use `table.delete`.
Array holes retain their existing meaning.

```luma
local a = array.create(3)     -- length 3; all three slots are holes
a[0] = "first"
a[2] = "last"
assert(#a == 3 and a[1] == nil)
a:insert(1, "middle")       -- same as array.insert(a, 1, "middle")
assert(#a == 4 and a[1] == "middle")
a:push("end")              -- append; array.insert(a, value) is unsupported
assert(a:last() == "end" and a:pop() == "end")

local fun collect(...) { return [...] }
local args = collect(1, nil) -- length 2; a trailing hole counts
local packed = array.pack(1, nil) -- retains a trailing hole
assert(#packed == 2)
local nested = [[1]]          -- an array containing an array
assert(nested[0][0] == 1)
```

Arrays have dynamic lengths, but ordinary indexed reads and writes must stay
within `[0, #a - 1]`; either raises an error outside that range. Use
`array.resize(a, n)` or `array.push`/`array.insert` to grow an array.
Assigning `nil` does not shorten it. `for (index, value in a)` visits every
slot, including holes. A single variable receives the index. Tables also
yield key then value. `pairs` and `ipairs` have been removed. Custom tables
or userdata can define `__iter(self)` to return an iterator function, state,
initial control value, and optional closing value. Array methods are
provided through the type's `__index`, so `a:sort()` works. Ordinary code
cannot assign a metatable to an individual array. `tostring(a)` displays
contents such as `[1, "x", nil]`; cycles appear as `<cycle>`. See
[ARRAY.md](ARRAY.md) for details.

Arrays compare lexicographically with `<`, `<=`, `>`, and `>=`: the first
different element decides, and a shorter equal prefix sorts first. A hole
sorts before a non-hole value. Array `==` still tests identity, so two
separately created arrays with equal contents are not equal.
`array.sort(a, comp)` is stable: equal elements retain their original order.
It needs temporary index storage for general inputs; see [ARRAY.md](ARRAY.md).

String and UTF-8 library position arguments and returned positions are also
**zero-based**. For example, `string.sub("abc", 0, 1) == "ab"` and
`string.find("abc", "b") == 1`. Negative positions still count backward from
the end; `-1` means the final byte. Pattern position captures (`()`) are also
zero-based. Strings are not directly indexable as `s[i]`. See
[STRING.md](STRING.md).

## Globals

An undeclared global name can be read but not assigned directly. This is a
compile-time restriction on the name, not a freeze of the table or array it
refers to. `global x` makes only `x` readable and writable; other undeclared
globals remain readable but not writable. `global *` makes all global names
readable and writable.

```luma
print(math.pi)               -- read an existing global
global total = 0             -- declare and initialize a writable global
total += 1
global fun report() { print(total) }

-- To temporarily allow Lua-style writes to any global:
global *
another_name = 1
```

`global<const> *` explicitly marks other global names read-only.
`global none` is **not** a strict mode; it declares a global named `none`.

## Array C API

C code still uses `lua.h`, `lauxlib.h`, and `lua_` names. Source-level `nil`
is still `LUA_TNIL` / `lua_pushnil` in the C API. The new type constant is
`LUA_TARRAY`. This example uses only ANSI C syntax:

```c
#include "lua.h"
#include "lauxlib.h"

static int make_numbers (lua_State *L) {
  lua_createarray(L, 3);         /* push an array of length 3, all holes */
  lua_pushinteger(L, 30);
  lua_seti(L, -2, 0);            /* write slot 0; pop 30 */
  lua_pushinteger(L, 10);
  lua_seti(L, -2, 1);
  lua_arrayresize(L, -1, 2);     /* discard the trailing hole */
  luaL_arraysort(L, -1, 0);      /* ascending order; 0 means no comparator */
  return 1;                     /* return the array [10, 30] */
}
```

| API | Purpose and stack effect |
| --- | --- |
| `lua_isarray(L, idx)` / `luaL_checktype(L, idx, LUA_TARRAY)` | Check whether a stack value is an array. |
| `lua_createarray(L, n)` | Push an array of length `n`, initially all holes. |
| `lua_arrayresize(L, idx, n)` / `lua_rawlen(L, idx)` | Change / query length, including holes. |
| `lua_geti`, `lua_rawgeti` / `lua_seti`, `lua_rawseti` | Read / write zero-based element indices; getters push a value, setters pop the top value. |
| `luaL_arrayinsert(L, idx, pos)` | Insert and pop the top value at `pos`, shifting later slots right. |
| `luaL_arraypush(L, idx)` | Append and pop the top value. |
| `luaL_arrayremove(L, idx, pos)` | Remove a slot, shift later slots left, and push the removed value (possibly nil). |
| `luaL_arraypop(L, idx)` / `luaL_arraylast(L, idx)` | Remove-and-push / only push the last value; both raise an error if empty. |
| `luaL_arraymove(L, fromidx, f, e, t, toidx)` | Copy the inclusive source range `[f, e]` to the destination starting at `t`; both ranges must fit in existing lengths; stack unchanged. |
| `luaL_arraysort(L, idx, comp)` | Sort in place; stack unchanged. `comp == 0` uses default `<`; otherwise pass the stack index of a comparison function. |

`idx`, `fromidx`, and `toidx` are **C stack indices**, not array element
indices. A C function's first argument is still at stack index `1`; only
array elements start at `0`. Reading a hole returns nil. Reading or writing
outside the array length raises an error, regardless of spare capacity. Use the
auxiliary APIs for insertions, removals, moves, and sorting to preserve array
length and hole semantics. See [ARRAY.md](ARRAY.md) and
[testes/array_c.c](testes/array_c.c) for boundary cases and more examples.

## VS Code syntax highlighting for `.luma`

The repository includes a local
[VS Code extension](editors/vscode-luma/README.md):

1. Copy the entire `editors/vscode-luma` folder into your VS Code user
   extensions directory and name it `neugwb.luma-language-0.1.0`. That
   directory is `%USERPROFILE%\.vscode\extensions` on Windows and
   `~/.vscode/extensions` on macOS/Linux.
2. Restart VS Code, open a `.luma` file, and check that the language indicator
   in the lower-right corner reads **Luma**.

The extension provides syntax highlighting, comment toggling, and bracket
pairing. It does not currently provide diagnostics, completion, or a language
server.
