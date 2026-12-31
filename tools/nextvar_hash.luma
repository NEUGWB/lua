-- Tables have only a hash part. Check its capacity without assuming the
-- old array/hash split, while preserving numeric-key and iterator tests.
local fun countentries (t) {
  local n = 0
  for (_ in pairs(t)) { n += 1 }
  return n
}

local fun checkhash (t, minimum) {
  if (not T) { return }
  local na, nh = T.querytab(t)
  assert(na == 0)
  assert(nh == 0 or nh & (nh - 1) == 0)
  assert(nh >= countentries(t))
  if (minimum != null) { assert(nh >= minimum) }
}

local a = {}
for (i = 1, 100) { a[i .. "+"] = true }
for (i = 1, 100) { a[i .. "+"] = null }
for (i = 1, 100) {
  a[i] = i
  assert(#a == i)
}
checkhash(a, 100)
for (i = 5, 95) { a[i] = null }
assert(countentries(a) == 9)
checkhash(a)
a[129] = 1
assert(a[129] == 1)
checkhash(a)

-- table.create reserves hash capacity; array.create is tested separately.
do {
  local t = table.create(1000)
  checkhash(t, 1000)
  t.x = 10
  assert(t.x == 10)
  checkhash(t, 1000)
}

do {
  local t = table.create(100)
  for (i = 1, 100) {
    t[#t + 1] = true
    assert(#t == i)
  }
  checkhash(t, 100)
}

-- ipairs still walks numeric keys of a table, starting at one.
local x = 0
for (k, v in ipairs{10, 20, 30; x = 12}) {
  x += 1
  assert(k == x and v == x * 10)
}
for (_ in ipairs{x = 12, y = 24}) { assert(false) }
x = false
local i = 0
for (k, v in ipairs{true, false, true, false}) {
  i += 1
  x = not x
  assert(x == v)
}
assert(i == 4)
assert(type(ipairs{}) == "function" and ipairs{} == ipairs{})
do {
  local f = ipairs{}
  local k, v = f({[math.mininteger] = 10}, math.maxinteger)
  assert(k == math.mininteger and v == 10)
  k, v = f({[math.mininteger] = 10}, k)
  assert(k == null)
}

-- Deleted entries and fresh insertions must keep the hash usable.
do {
  local t = {}
  for (i = 1, 2**11 - 1) { t[i .. ""] = true }
  for (i = 1, 1e5) {
    local key = i .. "."
    t[key] = true
    t[key] = null
  }
  assert(countentries(t) == 2**11 - 1)
  checkhash(t)
}

if (T) {
  local debug = require "debug"
  for (_, lib in ipairs{coroutine, debug, io, math, os, package,
                        string, table, array, utf8}) {
    checkhash(lib)
  }
  for (_, n in ipairs{0, 1, 2, 3, 7, 16, 31, 100, 257, 1001}) {
    local t = table.create(n)
    checkhash(t, n)
    for (j = 1, n) { t[j] = j }
    assert(#t == n)
    checkhash(t, n)
  }
}


