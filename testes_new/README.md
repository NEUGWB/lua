# Translated Luma tests

This directory contains the 44 Lua tests from `testes/`, translated into
`.luma` files. The original `.lua` tests remain unchanged. Regenerate the
Luma files from the repository root:

```sh
luma tools/translate_tests.luma
```

The converter applies general syntax changes and then the fixture-specific
adjustments in `tools/translate_tests_fixes.luma`. The latter check their source
context, so they must be updated if an original test changes.
`global_default.luma` is a Luma-specific regression test and is not
generated from `testes/`.

Run the suite from this directory, because some tests use relative paths:

```sh
cd testes_new
luma -e "global _port; _port = true" all.luma
```

On Windows, the ordinary build passes this portable suite. With the internal
`T` test library enabled under MSVC, `math.luma` has an upstream floating-point
rounding failure: `math.log(2^29, 2)` rounds just above 29, so its exact
integer assertion fails. The same value occurs in unmodified Lua 5.5.1.
