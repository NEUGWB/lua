-- Keep representative Lua spellings as negative tests. Each replacement
-- must compile and produce the expected result.
local fun check(old, modern, expected) {
  local legacy, err = load(old)
  assert(legacy == null and err != null, old)
  local current = assert(load(modern))
  assert(current() == expected, modern)
}

check("return function (x) return x + 1 end",
      "return (x => x + 1)(4)", 5)
check("function temp(a) return 'a' end; return temp(1)",
      "fun temp(a) { return 'a' }; return temp(1)", "a")
check("local function f(x) return x * 2 end; return f(3)",
      "local fun f(x) { return x * 2 }; return f(3)", 6)
check("if true then return 1 else return 2 end",
      "if (true) { return 1 } else { return 2 }", 1)
check("local n = 0; while n < 3 do n = n + 1 end; return n",
      "local n = 0; while (n < 3) { n += 1 }; return n", 3)
check("local n = 0; for i = 1, 3 do n = n + i end; return n",
      "local n = 0; for (i = 1, 3) { n += i }; return n", 6)
check("local n = 0; repeat n = n + 1 until n == 3; return n",
      "local n = 0; repeat { n += 1; if (n == 3) { break } }; return n", 3)
check("do local x = 4; return x end",
      "do { local x = 4; return x }", 4)
check("return 1 ~= 2", "return 1 != 2", true)

check("""if
math.sin(1)
then
  a=1
else
  a=2
end
return a
""", """if (math.sin(1)) {
  a=1
} else {
  a=2
}
return a
""", 1)

-- These old spellings still parse, but their meaning changed.
assert(assert(load("return nil"))() == null)  -- 'nil' is an ordinary name
assert(assert(load("return null"))() == null)
assert(assert(load("local nil = 7; return nil"))() == 7)
assert(assert(load("return 5 ^ 3"))() == 6)
assert(assert(load("return 2 ** 3"))() == 8)

print("legacy syntax migration tests OK")
