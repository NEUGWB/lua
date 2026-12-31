# Luma

Luma is a source-incompatible language based on Lua 5.5.1. It keeps Lua's
C API and much of its runtime architecture while changing the source syntax,
adding a separate zero-based `array` type, and making tables hash-only. Lua
users can start with the [Lua-to-Luma quick guide](LUA_TO_LUMA_EN.md)
([Chinese version](LUA_TO_LUMA.md)); see
[SYNTAX.md](SYNTAX.md), [ARRAY.md](ARRAY.md), and [STRING.md](STRING.md) for
details.

For `.luma` syntax highlighting in VS Code, see the local
[Luma language extension](editors/vscode-luma/README.md).

Build with `make` to produce the `luma` interpreter and `libluma.a` library.
For a single-file ANSI C build, use:

```sh
gcc -O2 -std=c89 -DLUA_USE_C89 -o luma onelua.c -lm
```

Luma source files use the `.luma` suffix. `require` searches for `.luma`
modules by default; configure its search path with `LUMA_PATH` or
`LUMA_PATH_0_1`. The corresponding C-module variables are `LUMA_CPATH` and
`LUMA_CPATH_0_1`, and interpreter startup uses `LUMA_INIT` or
`LUMA_INIT_0_1`. C headers and symbols still use their `lua_` names; the
bytecode signature is also unchanged. These names do not imply source or
bytecode compatibility with stock Lua.

The original `.lua` files in `testes/` are retained for reference. The Luma
suite in `testes_new/` is maintained directly; the old translator in `tools/`
is historical. The `manual/` directory remains the upstream Lua reference
manual, not a complete Luma manual.

Luma is not an official Lua release. Lua is developed by Lua.org and PUC-Rio;
the original copyright and license notice remains in [lua.h](lua.h).
