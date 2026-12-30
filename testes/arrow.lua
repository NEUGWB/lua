local twice = x => x * 2
assert(twice(7) == 14)

local add = (x, y) => x + y
assert(add(2, 5) == 7)
assert((() => 42)() == 42)
assert(((x) => x + 1)(4) == 5)

local offset = 3
local shifted = x => x + offset
assert(shifted(4) == 7)
offset = 5
assert(shifted(4) == 9)
local nested = x => y => x + y
assert(nested(4)(5) == 9)
local multiline = (x,
                   y) => x * y
assert(multiline(3, 4) == 12)

local start = debug.getinfo(1, "l").currentline + 1
local oneline = x => x + 1
assert(debug.getinfo(oneline, "S").lastlinedefined == start)
local start = debug.getinfo(1, "l").currentline + 1
local multiline_body = x =>
  x + 1
assert(debug.getinfo(multiline_body, "S").lastlinedefined == start + 1)
local start = debug.getinfo(1, "l").currentline + 1
local nested_lines = x => y =>
  x + y
assert(debug.getinfo(nested_lines, "S").lastlinedefined == start + 1)
assert(debug.getinfo(nested_lines(1), "S").lastlinedefined == start + 1)

local pack = (...) => [...]
local values = pack(10, null, 30)
assert(#values == 3 and values[0] == 10 and values[1] == null)

local fun pair(x, y) { return x, y }
local fun identity(x) { return x }
assert(identity(11) == 11)
fun global_arrow_test(x) { return x * 3 }
assert(global_arrow_test(3) == 9)
local holder = {value = 7}
fun holder:get() { return self.value }
assert(holder:get() == 7)
local anonymous = fun(x) { return x - 1 }
assert(anonymous(5) == 4)
local forward = x => pair(x, x + 1)
local a, b = forward(8)
assert(a == 8 and b == 9)

local ordinary = (2 + 3) * 4
assert(ordinary == 20)
local called = (twice)(6)
assert(called == 12)

assert(load("local function = 3; return function")() == 3)
assert(load("fun f(x) { return x + 1 }; return f(4)")() == 5)
assert(load("function f() {}") == null)
