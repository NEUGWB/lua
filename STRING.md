# Luma zero-based string positions

String and UTF-8 library positions now start at 0. Negative positions still
count backward from the end (`-1` is the final byte). This affects position
arguments and returned positions in `string.byte`, `string.sub`, `string.find`,
`string.match`, `string.gmatch`, and `string.unpack`, as well as `utf8.len`,
`utf8.codepoint`, `utf8.offset`, and `utf8.codes`. Pattern position captures
(`()`) are also zero-based. `string.find` still returns inclusive start and
end positions; for an empty match at the beginning it returns `0, -1`.

For example:

```luma
assert(string.byte("abc", 0) == 97)
assert(string.sub("abc", 0, 1) == "ab")
assert(string.find("abc", "b") == 1)
assert(utf8.offset("abc", 1) == 0)
```

Strings are not directly indexable with `s[i]`; use `string.byte` or
`string.sub`. Existing code that passes or consumes one-based string
positions needs to be updated.
