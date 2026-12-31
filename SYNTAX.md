# Luma source syntax

Among other changes, Luma changes four Lua source spellings:

| Meaning | Syntax |
| --- | --- |
| Empty value | `null` |
| Bitwise exclusive or | `^` |
| Exponentiation | `**` |
| Not equal | `!=` |

`**` remains right associative and has Lua's original exponentiation
precedence. `^` has the original bitwise exclusive-or precedence. Unary `~`
still means bitwise not. The old `~=` spelling is no longer accepted.
Logical `and`, `or`, and `not` also accept `&&`, `||`, and `!` respectively.
Both spellings keep Lua's precedence, short-circuiting, and operand-returning
semantics; `!` always returns a boolean.

These are source-level changes. The C API and runtime type name for the empty
value remain `LUA_TNIL` and `"nil"`. The word `nil` is now an ordinary name.

Blocks use braces. Condition and `for` headers require parentheses:

| Statement | Syntax |
| --- | --- |
| Branch | `if (cond) { ... } elseif (cond) { ... } else { ... }` |
| Conditional loop | `while (cond) { ... }` |
| Numeric loop | `for (i = first, last, step) { ... }` (open end) or `for (i = [first, last, step]) { ... }` (closed end) |
| Generic loop | `for (index, value in array) { ... }` or `for (key, value in table) { ... }` |
| Unconditional loop | `repeat { ... }` |
| Scoped block | `do { ... }` |
| Function | `fun name(args) { ... }` |

Tables and arrays can be used directly after `in`. Both yield index/key then
value; one variable receives the index/key. Array iteration includes
`null` holes, which do not stop the loop because the index is never `null`.
The `pairs` and `ipairs` globals are removed; `next` remains available for
raw traversal.

For a custom table or userdata, `__iter(self)` can return an iterator function,
state, initial control value, and optional closing value. The iterator may
return any number of values; its first result controls when iteration ends
(`null` stops it). The closing value is closed when the loop exits. Existing
iterator functions and iterator tuples still work, including `range(n)`.

`range(stop)` and `range(start, stop[, step])` return integer iterators for
generic `for`. The start is included and the stop is excluded, so
`for (i in range(#values)) { ... }` visits zero-based array indices.
The default start is zero, the default step is one, and a zero step is an
error. Negative steps count down; for example, `range(5, 0, -2)` yields
`5, 3, 1`.

Numeric `for` also starts at `first`. Its plain form excludes `last`, so
`for (i = 0, #values) { ... }` visits every array index. Brackets around the
range include `last`: `for (i = [0, 3]) { ... }` visits 0, 1, 2, 3.
The optional step belongs inside the brackets for a closed range. A negative
step counts down, using `>` for the open bound and `>=` for the closed bound.
An empty range runs zero times, and a zero step is an error.

The same function body syntax applies to local, global, method, and anonymous
functions. Parentheses and braces in the forms above cannot be omitted.
Expression-bodied functions use `x => x * 2` or `(x, y) => x + y`.
The single parameter may omit parentheses; the body is one expression and
its value is returned. `function` is now an ordinary name.
`continue` starts the next iteration of the nearest loop; `break` exits it.
Each `repeat` iteration gets a fresh scope for locals declared in the body.
The old `end` and `then` keywords, like `until`, are now ordinary names.

An undeclared global can be read but not assigned, even after other globals
are declared. This is a compile-time restriction on the name, not a freeze of
the value it refers to; `array.push(values, x)` and `config.option = x` can
still modify existing objects. Declare a writable name with `global name`
(or initialize it with `global name = value`), or use `global *` to make all
globals readable and writable. `global<const> *` makes all otherwise
undeclared globals read-only. `global fun name(args) { ... }` declares and
defines a global function.

Arithmetic and bitwise compound assignments are supported for variables and
indexed fields:

| Arithmetic | Bitwise |
| --- | --- |
| `+=` `-=` `*=` `/=` `//=` `%=` `**=` | `&=` `|=` `^=` `<<=` `>>=` |

For example, `count += 1`, `obj.total *= 2`, and `values[index()] <<= 1`.
The left-hand table and key are evaluated once, and the old value is read
before evaluating the right-hand expression. Compound assignment accepts one
target and one expression. Comparison operators have no assignment forms.

For tables and userdata, `__cmp(a, b)` handles `<`, `<=`, `>`, and `>=`.
It must return a number: negative if `a < b`, zero if they have the same
order, or positive if `a > b`. A non-number or NaN is an error. The `>` and
`>=` operators pass their operands in reverse order, as Lua does for its
order metamethods. Numeric and string comparisons retain their built-in
behavior. `__eq` remains separate and controls `==` and `!=`.
The old `__lt` and `__le` fields are no longer used.
