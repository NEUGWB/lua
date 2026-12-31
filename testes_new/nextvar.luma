-- $Id: testes/nextvar.lua $
-- See Copyright Notice in file lua.h

global <const> *

print('testing tables, next, and for')

local fun checkerror (msg, f, ...) {
  local s, err = pcall(f, ...)
  assert(not s and string.find(err, msg))
}



----------------------------------------------------------------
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


-- test size operation on tables with nils
assert(#{} == 0)
assert(#{null} == 0)
assert(#{null, null} == 0)
assert(#{null, null, null} == 0)
assert(#{null, null, null, null} == 0)
assert(#{1, 2, 3, null, null} == 3)
print'+'


do {
  local s1, s2 = math.randomseed()
  print(string.format(
    "testing length for some random tables (seeds 0X%x:%x)", s1, s2))
  local N = 130
  for ( i = 1, 1e3 ) {   -- create that many random tables
    local a = table.create(math.random(N))   -- initiate with random size
    for ( j = 1, math.random(N) ) {   -- add random number of random entries
      a[math.random(N)] = true
    }
    assert(#a == 0 or a[#a] and not a[#a + 1])
  }
}


do {  print("testing attack on table length")
  local t = {}
  local lim = math.floor(math.log(math.maxinteger, 2)) - 1
  for ( i = lim, 0, -1 ) {
    t[2**i] = true
  }
  assert(t[1 << lim])
  -- next loop should not take forever
  for ( i = 1, #t ) { }
}

local nofind = {}


-- next uses always the same iteration function
assert(next{} == next{})

local fun find (name) {
  local n,v
  while ( 1 ) {
    n,v = next(_G, n)
    if ( not n ) { return nofind }
    assert(_G[n] != undef)
    if ( n == name ) { return v }
  }
}

local fun find1 (name) {
  for ( n,v in pairs(_G) ) {
    if ( n==name ) { return v }
  }
  return null  -- not found
}


assert(print==find("print") and print == find1("print"))
assert(_G["print"]==find("print"))
assert(assert==find1("assert"))
assert(nofind==find("return"))
assert(not find1("return"))
_G["ret" .. "urn"] = undef
assert(nofind==find("return"))
_G["xxx"] = 1
assert(xxx==find("xxx"))

-- invalid key to 'next'
checkerror("invalid key", next, {10,20}, 3)

-- both 'pairs' and 'ipairs' need an argument
checkerror("bad argument", pairs)
checkerror("bad argument", ipairs)

print('+')

a = {}
for ( i=0,10000 ) {
  if ( math.fmod(i,10) != 0 ) {
    a['x'..i] = i
  }
}

local n = {n=0}
for ( i,v in pairs(a) ) {
  n.n = n.n+1
  assert(i and v and a[i] == v)
}
assert(n.n == 9000)
a = null

do {   -- clear global table
  local a = {}
  for ( n,v in pairs(_G) ) { a[n]=v }
  for ( n,v in pairs(a) ) {
    if ( not package.loaded[n] and type(v) != "function" and
       not string.find(n, "^[%u_]") ) {
      _G[n] = undef
    }
    collectgarbage()
  }
}


--

local fun checknext (a) {
  local b = {}
  do { local k,v = next(a); while ( k ) { b[k] = v; k,v = next(a,k) } }
  for ( k,v in pairs(b) ) { assert(a[k] == v) }
  for ( k,v in pairs(a) ) { assert(b[k] == v) }
}

checknext{1,x=1,y=2,z=3}
checknext{1,2,x=1,y=2,z=3}
checknext{1,2,3,x=1,y=2,z=3}
checknext{1,2,3,4,x=1,y=2,z=3}
checknext{1,2,3,4,5,x=1,y=2,z=3}

assert(#{} == 0)
assert(#{[-1] = 2} == 0)
for ( i=0,40 ) {
  local a = {}
  for ( j=1,i ) { a[j]=j }
  assert(#a == i)
}

-- 'maxn' is now deprecated, but it is easily defined in Lua
fun table.maxn (t) {
  local max = 0
  for ( k in pairs(t) ) {
    max = (type(k) == 'number') and math.max(max, k) or max
  }
  return max
}

assert(table.maxn{} == 0)
assert(table.maxn{["1000"] = true} == 0)
assert(table.maxn{["1000"] = true, [24.5] = 3} == 24.5)
assert(table.maxn{[1000] = true} == 1000)
assert(table.maxn{[10] = true, [100*math.pi] = print} == 100*math.pi)

table.maxn = null

-- int overflow
a = {}
for ( i=0,50 ) { a[2**i] = true }
assert(a[#a])

print('+')


do {    -- testing 'next' with all kinds of keys
  local a = {
    [1] = 1,                        -- integer
    [1.1] = 2,                      -- float
    ['x'] = 3,                      -- short string
    [string.rep('x', 1000)] = 4,    -- long string
    [print] = 5,                    -- C function
    [checkerror] = 6,               -- Lua function
    [coroutine.running()] = 7,      -- thread
    [true] = 8,                     -- boolean
    [io.stdin] = 9,                 -- userdata
    [{}] = 10,                      -- table
  }
  local b = {}; for ( i = 1, 10 ) { b[i] = true }
  for ( k, v in pairs(a) ) {
    assert(b[v]); b[v] = undef
  }
  assert(next(b) == null)        -- 'b' now is empty
}


-- erasing values
local t = {[{1}] = 1, [{2}] = 2, [string.rep("x ", 4)] = 3,
           [100.3] = 4, [4] = 5}

local n = 0
for ( k, v in pairs( t ) ) {
  n = n+1
  assert(t[k] == v)
  t[k] = undef
  collectgarbage()
  assert(t[k] == undef)
}
assert(n == 5)


do {
  print("testing next x GC of deleted keys")
  -- bug in 5.4.1
  local co = coroutine.wrap(fun (t) {
    for ( k, v in pairs(t) ) {
        local k1 = next(t)    -- all previous keys were deleted
        assert(k == k1)       -- current key is the first in the table
        t[k] = null
        local expected = (type(k) == "table" and k[1] or
                          type(k) == "function" and k() or
                          string.sub(k, 1, 1))
        assert(expected == v)
        coroutine.yield(v)
    }
  })
  local t = {}
  t[{1}] = 1    -- add several unanchored, collectable keys
  t[{2}] = 2
  t[string.rep("a", 50)] = "a"    -- long string
  t[string.rep("b", 50)] = "b"
  t[{3}] = 3
  t[string.rep("c", 10)] = "c"    -- short string
  t[fun () { return 10 }] = 10
  local count = 7
  while ( co(t) ) {
    collectgarbage("collect")   -- collect dead keys
    count = count - 1
  }
  assert(count == 0 and next(t) == null)    -- traversed the whole table
}


local fun test (a) {
  assert(not pcall(array.insert, a, 1, 20))
  array.insert(a, 10); array.insert(a, 1, 20)
  array.insert(a, 0, -1); array.insert(a, 40)
  array.insert(a, #a, 50)
  array.insert(a, 1, -2)
  assert(a[1] == -2 and a["1"] == null)
  assert(not pcall(array.insert, a, -1, 20))
  assert(not pcall(array.insert, a, #a + 1, 20))
  assert(array.remove(a, 0) == -1)
  assert(array.remove(a, 0) == -2)
  assert(array.remove(a, 0) == 10)
  assert(array.remove(a, 0) == 20)
  assert(array.remove(a, 0) == 40)
  assert(array.remove(a, 0) == 50)
  assert(array.remove(a) == null and #a == 0)
  assert(not pcall(array.remove, a, 0))
}

local hash = {n = 0, [-7] = "ban"}
assert(hash.n == 0 and hash[-7] == "ban")
assert(not pcall(array.insert, hash, 10))

a = []
test(a)

a = ['c', 'd']
array.insert(a, 2, 'a')
array.insert(a, 'b')
assert(array.remove(a, 0) == 'c')
assert(array.remove(a, 0) == 'd')
assert(array.remove(a, 0) == 'a')
assert(array.remove(a, 0) == 'b')
assert(array.remove(a) == null and #a == 0)

a = [10, 20, 30, 40]
assert(not pcall(array.remove, a, #a))
assert(not pcall(array.remove, a, -1))
assert(a[#a - 1] == 40)
assert(array.remove(a, #a - 1) == 40)
assert(a[#a - 1] == 30)
assert(array.remove(a, 1) == 20)
assert(a[#a - 1] == 30 and #a == 2)

-- Array operations require a real array, not a table proxy.
local proxy = setmetatable({}, {__len = fun () { return 0 }})
assert(not pcall(array.insert, proxy, 1))
assert(not pcall(array.sort, proxy))
assert(not pcall(array.concat, proxy))
assert(not pcall(array.remove, proxy))
assert(not pcall(array.insert, [], math.maxinteger, 20))

print('+')

a = {}
for ( i=1,1000 ) {
  a[i] = i; a[i - 1] = undef
}
assert(next(a,null) == 1000 and next(a,1000) == null)

assert(next({}) == null)
assert(next({}, null) == null)

for ( a,b in pairs{} ) { error"not here" }
for ( i=1,0 ) { error'not here' }
for ( i=0,1,-1 ) { error'not here' }
a = null; for ( i=1,1 ) { assert(not a); a=1 }; assert(a)
a = null; for ( i=1,1,-1 ) { assert(not a); a=1 }; assert(a)

do {
  print("testing floats in numeric for")
  local a
  -- integer count
  a = 0; for ( i=1, 1, 1 ) { a=a+1 }; assert(a==1)
  a = 0; for ( i=10000, 1e4, -1 ) { a=a+1 }; assert(a==1)
  a = 0; for ( i=1, 0.99999, 1 ) { a=a+1 }; assert(a==0)
  a = 0; for ( i=9999, 1e4, -1 ) { a=a+1 }; assert(a==0)
  a = 0; for ( i=1, 0.99999, -1 ) { a=a+1 }; assert(a==1)

  -- float count
  a = 0; for ( i=0, 0.999999999, 0.1 ) { a=a+1 }; assert(a==10)
  a = 0; for ( i=1.0, 1, 1 ) { a=a+1 }; assert(a==1)
  a = 0; for ( i=-1.5, -1.5, 1 ) { a=a+1 }; assert(a==1)
  a = 0; for ( i=1e6, 1e6, -1 ) { a=a+1 }; assert(a==1)
  a = 0; for ( i=1.0, 0.99999, 1 ) { a=a+1 }; assert(a==0)
  a = 0; for ( i=99999, 1e5, -1.0 ) { a=a+1 }; assert(a==0)
  a = 0; for ( i=1.0, 0.99999, -1 ) { a=a+1 }; assert(a==1)
}

do {  print("testing NaN in numeric for")
  local NaN = 0/0

  for ( i = 1, NaN, 1 ) { error("should not run the loop") }
  for ( i = 1, NaN, -1 ) { error("should not run the loop") }
  for ( i = 1.0, NaN ) { error("should not run the loop") }
  for ( i = 1.0, NaN, -1 ) { error("should not run the loop") }
  for ( i = NaN, 1 ) { error("should not run the loop") }
  for ( i = NaN, 1, -1 ) { error("should not run the loop") }

  -- NaN is not negative, so the loop must be ascending
  -- (that's somewhat arbitrary)
  for ( i = 2, 1, NaN ) { error("should not run the loop") }
  local s = 0; for ( i = 1, 5, NaN ) { s = s + 1 }; assert(s == 1)
}

do {   -- attempt to change the control variable
  local st, msg = load "for (i = 1, 10) { i = 10 }"
  assert(not st and string.find(msg, "assign to const variable 'i'"))

  local st, msg = load "for (v, k in pairs{}) { v = 10 }"
  assert(not st and string.find(msg, "assign to const variable 'v'"))
}

-- conversion
a = 0; for ( i="10","1","-2" ) { a=a+1 }; assert(a==5)

do {  -- checking types
  local c
  local fun checkfloat (i) {
    assert(math.type(i) == "float")
    c = c + 1
  }

  c = 0; for ( i = 1.0, 10 ) { checkfloat(i) }
  assert(c == 10)

  c = 0; for ( i = -1, -10, -1.0 ) { checkfloat(i) }
  assert(c == 10)

  local fun checkint (i) {
    assert(math.type(i) == "integer")
    c = c + 1
  }

  local m = math.maxinteger
  c = 0; for ( i = m, m - 10, -1 ) { checkint(i) }
  assert(c == 11)

  c = 0; for ( i = 1, 10.9 ) { checkint(i) }
  assert(c == 10)

  c = 0; for ( i = 10, 0.001, -1 ) { checkint(i) }
  assert(c == 10)

  c = 0; for ( i = 1, "10.8" ) { checkint(i) }
  assert(c == 10)

  c = 0; for ( i = 9, "3.4", -1 ) { checkint(i) }
  assert(c == 6)

  c = 0; for ( i = 0, " -3.4  ", -1 ) { checkint(i) }
  assert(c == 4)

  c = 0; for ( i = 100, "96.3", -2 ) { checkint(i) }
  assert(c == 2)

  c = 0; for ( i = 1, math.huge ) { if ( i > 10 ) { break }; checkint(i) }
  assert(c == 10)

  c = 0; for ( i = -1, -math.huge, -1 ) {
           if ( i < -10 ) { break }; checkint(i)
          }
  assert(c == 10)


  for ( i = math.mininteger, -10e100 ) { assert(false) }
  for ( i = math.maxinteger, 10e100, -1 ) { assert(false) }

}


do {   -- testing other strange cases for numeric 'for'

  local fun checkfor (from, to, step, t) {
    local c = 0
    for ( i = from, to, step ) {
      c = c + 1
      assert(i == t[c])
    }
    assert(c == #t)
  }

  local maxi = math.maxinteger
  local mini = math.mininteger

  checkfor(mini, maxi, maxi, {mini, -1, maxi - 1})

  checkfor(mini, math.huge, maxi, {mini, -1, maxi - 1})

  checkfor(maxi, mini, mini, {maxi, -1})

  checkfor(maxi, mini, -maxi, {maxi, 0, -maxi})

  checkfor(maxi, -math.huge, mini, {maxi, -1})

  checkfor(maxi, mini, 1, {})
  checkfor(mini, maxi, -1, {})

  checkfor(maxi - 6, maxi, 3, {maxi - 6, maxi - 3, maxi})
  checkfor(mini + 4, mini, -2, {mini + 4, mini + 2, mini})

  local step = maxi // 10
  local c = mini
  for ( i = mini, maxi, step ) {
    assert(i == c)
    c = c + step
  }

  c = maxi
  for ( i = maxi, mini, -step ) {
    assert(i == c)
    c = c - step
  }

  checkfor(maxi, maxi, maxi, {maxi})
  checkfor(maxi, maxi, mini, {maxi})
  checkfor(mini, mini, maxi, {mini})
  checkfor(mini, mini, mini, {mini})
}


checkerror("'for' step is zero", fun () {
  for ( i = 1, 10, 0 ) { }
})

checkerror("'for' step is zero", fun () {
  for ( i = 1, -10, 0 ) { }
})

checkerror("'for' step is zero", fun () {
  for ( i = 1.0, -10, 0.0 ) { }
})

collectgarbage()


-- testing generic 'for'

local fun f (n, p) {
  local t = []; for ( i=1,p ) { t[i - 1] = i*10 }
  return fun (_, n, ...) {
           assert(select("#", ...) == 0)  -- no extra arguments
           if ( n > 0 ) {
             n = n-1
             return n, array.unpack(t)
           }
         }, null, n
}

local x = 0
for ( n,a,b,c,d in f(5,3) ) {
  x = x+1
  assert(a == 10 and b == 20 and c == 30 and d == null)
}
assert(x == 5)



-- testing __pairs and __ipairs metamethod
a = {}
do {
  local x,y,z = pairs(a)
  assert(type(x) == 'function' and y == a and z == null)
}

local fun foo (e,i) {
  assert(e == a)
  if ( i <= 10 ) { return i+1, i+2 }
}

local fun foo1 (e,i) {
  i = i + 1
  assert(e == a)
  if ( i <= e.n ) { return i,a[i] }
}

local closed = false
setmetatable(a, {__pairs = fun (x) {
  local tbc = setmetatable({}, {__close = fun () { closed = true }})
  return foo, x, 0, tbc
 }})

local i = 0
for ( k,v in pairs(a) ) {
  i = i + 1
  assert(k == i and v == k+1)
}
assert(closed)   -- 'tbc' has been closed

a.n = 5
a[3] = 30

-- testing ipairs with metamethods
a = {n=10}
setmetatable(a, { __index = fun (t,k) {
                     if ( k <= t.n ) { return k * 10 }
                  }})
i = 0
for ( k,v in ipairs(a) ) {
  i = i + 1
  assert(k == i and v == i * 10)
}
assert(i == a.n)


-- testing yield inside __pairs
do {
  local t = setmetatable({10, 20, 30}, {__pairs = fun (t) {
    local inc = coroutine.yield()
    return fun (t, i) {
             if ( i > 1 ) { return i - inc, t[i - inc]  } else { return null }
           }, t, #t + 1
  }})

  local res = {}
  local co = coroutine.wrap(fun () {
    for ( i,p in pairs(t) ) { res[#res + 1] = p }
  })

  co()     -- start coroutine
  co(1)    -- continue after yield
  assert(res[1] == 30 and res[2] == 20 and res[3] == 10 and #res == 3)

}

print"OK"
