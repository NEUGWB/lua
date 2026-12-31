# Translated Lua tests

This directory contains the 44 Lua tests from `testes/`, translated for this
fork. The original tests remain unchanged. Regenerate the Lua files from the
repository root with this fork's interpreter:

```sh
lua tools/translate_tests.lua
```

The converter applies general syntax changes and then the fixture-specific
adjustments in `tools/translate_tests_fixes.lua`. The latter check their source
context, so they must be updated if an original test changes.

Run the suite from this directory, because some tests use relative paths:

```sh
cd testes_new
lua -e "_port = true" all.lua
```

On Windows, the ordinary build passes this portable suite. With the internal
`T` test library enabled under MSVC, `math.lua` has an upstream floating-point
rounding failure: `math.log(2^29, 2)` rounds just above 29, so its exact
integer assertion fails. The same value occurs in unmodified Lua 5.5.1.
