local literal = [1, 2, 3]
assert(type(literal) == "array" and #literal == 3 and literal[3] == 3)
assert(type({1, 2, 3}) == "table")
assert(type([]) == "array" and #[] == 0)
local sparse = [1, nil, 3, nil]
assert(#sparse == 4 and sparse[2] == nil and sparse[4] == nil)
local nested = [ [1, 2], [3, 4] ]
assert(#nested == 2 and nested[1][2] == 2 and nested[2][1] == 3)

local function capture(...) return [...] end
local captured = capture(1, nil, 3, nil)
assert(#captured == 4 and captured[1] == 1 and
       captured[2] == nil and captured[3] == 3 and captured[4] == nil)
assert(#capture() == 0)
local function prefixed(...) return [0, ...] end
local pref = prefixed(1, nil, 3, nil)
assert(#pref == 5 and pref[1] == 0 and pref[5] == nil)
local function values() return 1, nil, 3, nil end
local expanded = [values()]
assert(#expanded == 4 and expanded[1] == 1 and expanded[4] == nil)
local limited = [values(), 9]
assert(#limited == 2 and limited[1] == 1 and limited[2] == 9)
local function noresults() end
assert(#[noresults()] == 0)
local fixed = [7, noresults()]
assert(#fixed == 1 and fixed[1] == 7)
assert(load("return function() return [...] end") == nil)
local many = assert(load("return [" .. string.rep("nil,", 120) .. "1]"))()
assert(#many == 121 and many[1] == nil and many[120] == nil and
       many[121] == 1)
local dumped = assert(load(string.dump(function () return [1, nil, 3] end)))()
assert(type(dumped) == "array" and #dumped == 3 and dumped[2] == nil)
local emptyargs = array.create(100)
assert(#capture(array.unpack(emptyargs)) == 100)

local a = array.create(2)
assert(type(a) == "array" and #a == 2)
assert(rawlen(a) == 2)
assert(a[1] == nil and a[2] == nil)
local holes = array.create(4)
holes[2] = "middle"
assert(#holes == 4 and holes[1] == nil and holes[3] == nil and
       holes[4] == nil)
holes[2] = nil
assert(#holes == 4 and holes[2] == nil)
array.insert(holes, 2, "value")
assert(#holes == 5 and holes[2] == "value" and holes[5] == nil)
assert(array.remove(holes, 2) == "value" and #holes == 4)

a[1] = "one"
a[4] = 4
assert(#a == 4 and a[1] == "one" and a[3] == nil and a[4] == 4)
assert(a[4.0] == 4)
rawset(a, 2, "two")
assert(rawget(a, 2) == "two")
rawset(a, 2, nil)

local n = 0
for i, v in ipairs(a) do
  n = n + 1
  assert(i == 1 and v == "one")
end
assert(n == 1)

local count = 0
for i, v in pairs(a) do
  count = count + 1
  assert(i == count)
  assert(v == ({"one", nil, nil, 4})[i])
end
assert(count == 4)

array.resize(a, 1)
assert(#a == 1 and a[4] == nil)
a[4] = "new"
assert(a[2] == nil and a[4] == "new")

assert(not pcall(function () a[0] = 1 end))
assert(not pcall(function () a["bad"] = 1 end))
assert(not pcall(array.create, -1))

local seq = array.pack(3, 1, nil, 2)
assert(type(seq) == "array" and #seq == 4 and seq[3] == nil)
array.insert(seq, 2, 4)
assert(#seq == 5 and seq[2] == 4 and seq[3] == 1 and seq[4] == nil)
array.insert(seq, nil)
assert(#seq == 6 and seq[6] == nil)
assert(array.remove(seq, 4) == nil)
assert(#seq == 5 and seq[4] == 2)
assert(array.remove(seq) == nil and #seq == 4)
assert(not pcall(array.insert, seq, 0, 9))
assert(not pcall(array.remove, seq, 5))
assert(array.remove(array.create()) == nil)

local moved = array.pack("a", "b", "c")
assert(array.move(moved, 1, 2, 2) == moved)
assert(#moved == 3 and moved[1] == "a" and moved[2] == "a" and moved[3] == "b")
local target = array.create()
assert(array.move(moved, 2, 3, 3, target) == target)
assert(#target == 4 and target[1] == nil and target[3] == "a" and target[4] == "b")
assert(not pcall(array.move, moved, 0, 1, 1))
assert(not pcall(array.move, moved, 1, 2, 0))

local sorted = array.pack(3, 1, 4, 2)
array.sort(sorted)
assert(array.concat(sorted, ",") == "1,2,3,4")
array.sort(sorted, function (x, y) return x > y end)
assert(array.concat(sorted, ",", 2, 3) == "3,2")
local x, y, z = array.unpack(sorted, 2, 4)
assert(x == 3 and y == 2 and z == 1)
assert(select("#", array.unpack(seq)) == #seq)
assert(not pcall(array.sort, array.pack(1, nil)))
assert(not pcall(array.concat, array.pack("a", nil)))
assert(not pcall(array.insert, {}, 1))
assert(table.insert == nil and table.sort == nil and table.unpack == nil)

local t = {1, 2, 3}
assert(#t == 3 and t[1] == 1 and t[3] == 3)
t[2] = nil
assert(t[2] == nil)
t[2] = 2
assert(#t == 3)
count = 0
for k, v in pairs(t) do
  assert(k == v)
  count = count + 1
end
assert(count == 3)
assert(pcall(next, {[1] = "a", [2] = "b"}, 1.0))

local weak = setmetatable({}, {__mode = "v"})
weak[1] = {value = 1}
collectgarbage("collect")
assert(weak[1] == nil)

local keyed = {[a] = "array key"}
assert(keyed[a] == "array key")

for i = 1, 200 do
  a[i] = {value = i}
end
collectgarbage("collect")
for i = 1, 200 do
  assert(a[i].value == i)
end

collectgarbage("generational")
collectgarbage("collect")
a[201] = {value = 201}
collectgarbage("collect")
assert(a[201].value == 201)

for i = 202, 300 do
  a[i] = {value = i}
  collectgarbage("step")
end
collectgarbage("collect")
for i = 202, 300 do
  assert(a[i].value == i)
end

print("array tests OK")
