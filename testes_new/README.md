# Luma tests

These `.luma` files are the maintained Luma test suite. Some began as
translations of the original Lua tests in `testes/`, but the languages have
diverged; edit and run the `.luma` files directly. The old converter in
`tools/` is historical and must not be used to regenerate this directory.

Run the suite from this directory, because some tests use relative paths:

```sh
cd testes_new
luma -e "global _port; _port = true" all.luma
```

On Windows, the ordinary build passes this portable suite. With the internal
`T` test library enabled under MSVC, `math.luma` has an upstream floating-point
rounding failure: `math.log(2^29, 2)` rounds just above 29, so its exact
integer assertion fails. The same value occurs in unmodified Lua 5.5.1.
