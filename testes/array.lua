local literal = [1, 2, 3]
assert(type(literal) == "array" and #literal == 3 and
       literal[0] == 1 and literal[2] == 3 and literal[3] == null)
assert(type({1, 2, 3}) == "table")
assert(type([]) == "array" and #[] == 0)
local sparse = [1, null, 3, null]
assert(#sparse == 4 and sparse[1] == null and sparse[3] == null)
local nested = [ [1, 2], [3, 4] ]
assert(#nested == 2 and nested[0][1] == 2 and nested[1][0] == 3)
local compact = [[1]]
assert(type(compact) == "array" and #compact == 1 and
       type(compact[0]) == "array" and #compact[0] == 1 and
       compact[0][0] == 1)

local function capture(...) { return [...] }
local captured = capture(1, null, 3, null)
assert(#captured == 4 and captured[0] == 1 and
       captured[1] == null and captured[2] == 3 and captured[3] == null)
assert(#capture() == 0)
local function prefixed(...) { return [0, ...] }
local pref = prefixed(1, null, 3, null)
assert(#pref == 5 and pref[0] == 0 and pref[4] == null)
local function values() { return 1, null, 3, null }
local expanded = [values()]
assert(#expanded == 4 and expanded[0] == 1 and expanded[3] == null)
local limited = [values(), 9]
assert(#limited == 2 and limited[0] == 1 and limited[1] == 9)
local function noresults() {}
assert(#[noresults()] == 0)
local fixed = [7, noresults()]
assert(#fixed == 1 and fixed[0] == 7)
assert(load("return function() { return [...] }") == null)
local many = assert(load("return [" .. string.rep("null,", 120) .. "1]"))()
assert(#many == 121 and many[0] == null and many[119] == null and
       many[120] == 1)
local dumped = assert(load(string.dump(function () { return [1, null, 3] })))()
assert(type(dumped) == "array" and #dumped == 3 and dumped[1] == null)
local emptyargs = array.create(100)
assert(#capture(array.unpack(emptyargs)) == 100)

local a = array.create(2)
assert(type(a) == "array" and #a == 2)
assert(rawlen(a) == 2)
assert(a[0] == null and a[1] == null and a[2] == null)
local holes = array.create(4)
holes[1] = "middle"
assert(#holes == 4 and holes[0] == null and holes[2] == null and
       holes[3] == null)
holes[1] = null
assert(#holes == 4 and holes[1] == null)
array.insert(holes, 1, "value")
assert(#holes == 5 and holes[1] == "value" and holes[4] == null)
assert(array.remove(holes, 1) == "value" and #holes == 4)

a[0] = "zero"
a[3] = 4
assert(#a == 4 and a[0] == "zero" and a[2] == null and a[3] == 4)
assert(a[3.0] == 4)
rawset(a, 1, "one")
assert(rawget(a, 1) == "one")
rawset(a, 1, null)
assert(rawget(a, 0) == "zero" and rawget(a, 4) == null)

local n = 0
for (i, v in ipairs(a)) {
  n = n + 1
  assert(i == 0 and v == "zero")
}
assert(n == 1)

local count = 0
for (i, v in pairs(a)) {
  count = count + 1
  assert(i == count - 1)
  assert(v == ({[0] = "zero", [3] = 4})[i])
}
assert(count == 4)
assert(next(a, 3) == null)
assert(not pcall(next, a, -1))

array.resize(a, 1)
assert(#a == 1 and a[3] == null)
a[3] = "new"
assert(#a == 4 and a[1] == null and a[3] == "new")

assert(not pcall(function () { a[-1] = 1 }))
assert(not pcall(function () { a["bad"] = 1 }))
assert(a[-1] == null and a["bad"] == null)
assert(not pcall(array.create, -1))

local seq = array.pack(3, 1, null, 2)
assert(type(seq) == "array" and #seq == 4 and seq[2] == null)
array.insert(seq, 1, 4)
assert(#seq == 5 and seq[1] == 4 and seq[2] == 1 and seq[3] == null)
array.insert(seq, null)
assert(#seq == 6 and seq[5] == null)
assert(array.remove(seq, 3) == null)
assert(#seq == 5 and seq[3] == 2)
assert(array.remove(seq) == null and #seq == 4)
array.insert(seq, 0, 9)
assert(#seq == 5 and seq[0] == 9 and seq[1] == 3)
assert(not pcall(array.insert, seq, -1, 9))
assert(not pcall(array.insert, seq, 6, 9))
assert(not pcall(array.remove, seq, 5))
assert(not pcall(array.remove, seq, -1))
assert(array.remove(array.create()) == null)
assert(#array.create() == 0)

local moved = array.pack("a", "b", "c")
assert(array.move(moved, 0, 1, 1) == moved)
assert(#moved == 3 and moved[0] == "a" and moved[1] == "a" and moved[2] == "b")
local target = array.create()
assert(array.move(moved, 1, 2, 2, target) == target)
assert(#target == 4 and target[0] == null and target[2] == "a" and target[3] == "b")
assert(array.move(moved, 1, 2, 0) == moved)
assert(moved[0] == "a" and moved[1] == "b" and moved[2] == "b")
assert(array.move(moved, 2, 1, 0) == moved)  -- empty range
assert(not pcall(array.move, moved, -1, 1, 1))
assert(not pcall(array.move, moved, 0, 1, -1))

local sorted = array.pack(3, 1, 4, 2)
array.sort(sorted)
assert(array.concat(sorted, ",") == "1,2,3,4")
local two = [2, 1]
array.sort(two)
assert(two[0] == 1 and two[1] == 2)
local three = [3, 2, 1]
array.sort(three)
assert(three[0] == 1 and three[1] == 2 and three[2] == 3)
local empty = []
array.sort(empty)
assert(#empty == 0)
array.sort(sorted, function (x, y) { return x > y })
assert(array.concat(sorted, ",", 1, 2) == "3,2")
local x, y, z = array.unpack(sorted, 1, 3)
assert(x == 3 and y == 2 and z == 1)
assert(select("#", array.unpack(seq)) == #seq)
assert(not pcall(array.sort, array.pack(1, null)))
assert(not pcall(array.concat, array.pack("a", null)))
assert(array.concat(array.create(), ",") == "")
assert(select("#", array.unpack(array.create())) == 0)
assert(not pcall(array.insert, {}, 1))
assert(table.insert == null and table.sort == null and table.unpack == null)

local t = {1, 2, 3}
assert(#t == 3 and t[1] == 1 and t[3] == 3)
t[2] = null
assert(t[2] == null)
t[2] = 2
assert(#t == 3)
count = 0
for (k, v in pairs(t)) {
  assert(k == v)
  count = count + 1
}
assert(count == 3)
assert(pcall(next, {[1] = "a", [2] = "b"}, 1.0))

local weak = setmetatable({}, {__mode = "v"})
weak[1] = {value = 1}
collectgarbage("collect")
assert(weak[1] == null)

local keyed = {[a] = "array key"}
assert(keyed[a] == "array key")

for (i = 1, 200) {
  a[i] = {value = i}
}
collectgarbage("collect")
for (i = 1, 200) {
  assert(a[i].value == i)
}

collectgarbage("generational")
collectgarbage("collect")
a[201] = {value = 201}
collectgarbage("collect")
assert(a[201].value == 201)

for (i = 202, 300) {
  a[i] = {value = i}
  collectgarbage("step")
}
collectgarbage("collect")
for (i = 202, 300) {
  assert(a[i].value == i)
}

print("array tests OK")
