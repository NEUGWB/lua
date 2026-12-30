local x = 12
x += 3
assert(x == 15)
x -= 5
assert(x == 10)
x *= 4
assert(x == 40)
x /= 5
assert(x == 8)
x //= 3
assert(x == 2)
x %= 2
assert(x == 0)
x = 3
x **= 2
assert(x == 9)

x = 6
x &= 3
assert(x == 2)
x |= 8
assert(x == 10)
x ^= 3
assert(x == 9)
x <<= 1
assert(x == 18)
x >>= 2
assert(x == 4)

local t = {value = 3}
t.value += 4
assert(t.value == 7)
t["value"] **= 2
assert(t.value == 49)

local keys = 0
local tables = 0
local function key() { keys += 1; return "value" }
local function gettable() { tables += 1; return t }
gettable()[key()] -= 9
assert(t.value == 40 and keys == 1 and tables == 1)

local old = {value = 3}
old.value += (function () { old.value = 100; return 5 })()
assert(old.value == 8)

local selected = {value = 3}
local original = selected
selected.value += (function () { selected = {value = 100}; return 5 })()
assert(original.value == 8 and selected.value == 100)

local name = "value"
original[name] += (function () { name = "other"; return 2 })()
assert(original.value == 10 and original.other == null)

local proxy = setmetatable({}, {
  __index = function (_, k) { assert(k == "value"); return 10 },
  __newindex = function (_, k, v) { assert(k == "value"); x = v }
})
proxy.value += 7
assert(x == 17)

local reads, adds, writes = 0, 0, 0
local number = setmetatable({}, {
  __add = function (_, rhs) { adds += 1; return rhs + 10 }
})
local object = setmetatable({}, {
  __index = function (_, key) {
    assert(key == "value")
    reads += 1
    return number
  },
  __newindex = function (_, key, result) {
    assert(key == "value" and result == 12)
    writes += 1
  }
})
object.value += 2
assert(reads == 1 and adds == 1 and writes == 1)

local a = [5]
a[0] *= 3
assert(a[0] == 15)

local function upvalue() { x <<= 1 }
upvalue()
assert(x == 34)
x += (function () { x = 100; return 1 })()
assert(x == 35)

compound_global = 4
compound_global |= 2
assert(compound_global == 6)

assert(load("local y = 1; y += 2, 3") == null)
assert(load("local y = 1; y != 2") == null)
assert(load("1 += 2") == null)
print("compound assignment tests OK")
