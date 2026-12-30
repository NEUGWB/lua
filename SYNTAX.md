# Source syntax

This fork changes four source spellings:

| Meaning | Syntax |
| --- | --- |
| Empty value | `null` |
| Bitwise exclusive or | `^` |
| Exponentiation | `**` |
| Not equal | `!=` |

`**` remains right associative and has Lua's original exponentiation
precedence. `^` has the original bitwise exclusive-or precedence. Unary `~`
still means bitwise not. The old `~=` spelling is no longer accepted.

These are source-level changes. The C API and runtime type name for the empty
value remain `LUA_TNIL` and `"nil"`. The word `nil` is now an ordinary name.

`continue` starts the next iteration of the nearest `for`, `while`, or
`repeat` loop. In a `repeat` loop it evaluates the `until` condition, with
locals declared earlier in the loop body still in scope. As with `goto`, a
`continue` in `repeat` cannot jump over a later local declaration into its
scope.
