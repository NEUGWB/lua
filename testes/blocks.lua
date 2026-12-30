local function invalid (source) {
  assert(load(source) == null, source)
}

invalid("if true { }")
invalid("if (true) return 1")
invalid("if (true) { } elseif true { }")
invalid("if (true) { } else return 1")
invalid("if (true) then end")
invalid("while true { }")
invalid("while (true) do break end")
invalid("for i = 1, 2 { }")
invalid("for (i = 1, 2) do end")
invalid("for k in pairs({}) { }")
invalid("repeat break end")
invalid("do local x = 1 end")
invalid("return function() return 1 end")
invalid("local function f() return 1 end")
invalid("function f() return 1 end")

local end, then = 1, 2
assert(end + then == 3)

local branch = 0
if (false) {
  branch = 1
} elseif (true) {
  branch = 2
} else {
  branch = 3
}
assert(branch == 2)
if (false) {} else { branch = 4 }
assert(branch == 4)

local x = 0
do {
  local x = 99
  assert(x == 99)
}
assert(x == 0)

while (x < 3) {
  x = x + 1
  if (x == 2) { continue }
}
assert(x == 3)

local total = 0
for (i = 1, 3) { total = total + i }
assert(total == 6)
for (k, v in pairs({a = 3, b = 4})) { total = total + v }
assert(total == 13)

local f
function f(n) { return n + 1 }
assert(f(4) == 5)
local function square(n) { return n * n }
assert(square(4) == 16)
local anonymous = function (n) { return n + 2 }
assert(anonymous(4) == 6)

local object = {value = 1}
function object:add(n) { self.value = self.value + n }
object:add(4)
assert(object.value == 5)

assert(load("global function block_test_global(n) { return n * 2 }"))()
assert(_G.block_test_global(3) == 6)

local tablearg = {}
local function take(t) { return t.value }
if (true) { tablearg = {value = take{value = 7}} }
assert(tablearg.value == 7)

local label = 0
do {
  goto done
  label = 1
  ::done::
}
assert(label == 0)

print("block syntax tests OK")
