-- $Id: testes/vararg.lua $
-- See Copyright Notice in file lua.h

print('testing vararg')

local fun f (a, ...t) {
  local x = {n = select('#', ...), ...}
  assert(x.n == t.n)
  for ( i = 1, x.n ) {
    assert(a[i] == x[i] and x[i] == t[i])
  }
  return x.n
}

local fun c12 (...) {
  assert(arg == _G.arg)    -- no local 'arg'
  local x = {...}; x.n = #x
  local res = (x.n==2 and x[1] == 1 and x[2] == 2)
  if ( res ) { res = 55 }
  return res, 2
}

local fun vararg (... t) { return t }

local call = fun (f, args) {
  local n = args.n or #args
  local values = array.create(n)
  for (i = 1, n) { values[i - 1] = args[i] }
  return f(array.unpack(values))
}

assert(f() == 0)
assert(f({1,2,3}, 1, 2, 3) == 3)
assert(f({"alo", null, 45, f, null}, "alo", null, 45, f, null) == 5)

assert(vararg().n == 0)
assert(vararg(null, null).n == 2)

assert(c12(1,2)==55)
local a,b = assert(call(c12, {1,2}))
assert(a == 55 and b == 2)
a = call(c12, {1,2;n=2})
assert(a == 55 and b == 2)
a = call(c12, {1,2;n=1})
assert(not a)
assert(c12(1,2,3) == false)
local a = vararg(call(next, {_G,null;n=2}))
local b,c = next(_G)
assert(a[1] == b and a[2] == c and a.n == 2)
a = vararg(call(call, {c12, {1,2}}))
assert(a.n == 2 and a[1] == 55 and a[2] == 2)
a = call(print, {'+'})
assert(a == null)

local t = {1, 10}
fun t:f (...) { local arg = {...}; return self[...]+#arg }
assert(t:f(1,4) == 3 and t:f(2) == 11)
print('+')

local lim = 20
local i, a = 1, {}
while ( i <= lim ) { a[i] = i+0.3; i=i+1 }

fun f(a, b, c, d, ...) {
  local more = {...}
  assert(a == 1.3 and more[1] == 5.3 and
         more[lim-4] == lim+0.3 and not more[lim-3])
}

local fun g (a,b,c) {
  assert(a == 1.3 and b == 2.3 and c == 3.3)
}

call(f, a)
call(g, a)

a = {}
i = 1
while ( i <= lim ) { a[i] = i; i=i+1 }
assert(call(math.max, a) == lim)

print("+")


-- new-style varargs

local fun oneless (a, ...) { return ... }

fun f (n, a, ...) {
  local b
  assert(arg == _G.arg)   -- no local 'arg'
  if ( n == 0 ) {
    local b, c, d = ...
    return a, b, c, d, oneless(oneless(oneless(...)))
  } else {
    n, b, a = n-1, ..., a
    assert(b == ...)
    return f(n, a, ...)
  }
}

a,b,c,d,e = assert(f(10,5,4,3,2,1))
assert(a==5 and b==4 and c==3 and d==2 and e==1)

a,b,c,d,e = f(4)
assert(a==null and b==null and c==null and d==null and e==null)


do {  -- vararg expressions using unpack
  local fun aux (a, v, ...t) {
    for ( k, val in pairs(v) ) { t[k] = val }
    return ...
  }

  local t = array.pack(aux(10, {11, [5] = 24}, 1, 2, 3, null, 4))
  assert(#t == 5 and t[0] == 11 and t[1] == 2 and t[2] == 3
                  and t[3] == null and t[4] == 24)

  local t = array.pack(aux(null, {1, [20] = "a", [30] = "b", n = 30}))
  assert(#t == 30 and t[0] == 1 and t[19] == "a" and t[29] == "b")
  -- table has only those four elements
  assert(t[1] == null and t[28] == null)

  local a, b, c, d = aux(null, {}, 10, 20, 30)
  assert(a == 10 and b == 20 and c == 30 and d == null)

  local fun aux (a, b, n, ...t) { t.n = n; return b, ... }
  local t = array.pack(aux(10, 1, 10000))
  assert(#t == 10001 and t[0] == 1 and t[10000] == null)

  local fun checkerr (emsg, f, ...) {
    local st, msg = pcall(f, ...)
    assert(not st and string.find(msg, emsg))
  }
  checkerr("no proper 'n'", aux, 1, 1, -1)
  checkerr("no proper 'n'", aux, 1, 1, math.maxinteger)
  checkerr("no proper 'n'", aux, 1, 1, math.mininteger)
  checkerr("no proper 'n'", aux, 1, 1, 1.0)
}

-- varargs for main chunks
local f = assert(load""" return {...} """)
local x = f(2,3)
assert(x[1] == 2 and x[2] == 3 and x[3] == undef)


f = load"""
  local x = {...}
  for ( i=1,select('#', ...) ) { assert(x[i] == select(i, ...)) }
  assert(x[select('#', ...)+1] == undef)
  return true
"""

assert(f("a", "b", null, {}, assert))
assert(f())

a = {select(3, array.unpack([10,20,30,40]))}
assert(#a == 2 and a[1] == 30 and a[2] == 40)
a = {select(1)}
assert(next(a) == null)
a = {select(-1, 3, 5, 7)}
assert(a[1] == 7 and a[2] == undef)
a = {select(-2, 3, 5, 7)}
assert(a[1] == 5 and a[2] == 7 and a[3] == undef)
pcall(select, 10000)
pcall(select, -10000)


-- bug in 5.2.2

fun f(p1, p2, p3, p4, p5, p6, p7, p8, p9, p10,
p11, p12, p13, p14, p15, p16, p17, p18, p19, p20,
p21, p22, p23, p24, p25, p26, p27, p28, p29, p30,
p31, p32, p33, p34, p35, p36, p37, p38, p39, p40,
p41, p42, p43, p44, p45, p46, p48, p49, p50, ...) {
  local a1,a2,a3,a4,a5,a6,a7
  local a8,a9,a10,a11,a12,a13,a14
}

-- assertion fail here
f()

-- missing arguments in tail call
do {
  local fun f(a,b,c) { return c, b }
  local fun g() { return f(1,2) }
  local a, b = g()
  assert(a == null and b == 2)
}


do {  -- vararg parameter used in nested functions
  local fun foo (...tab1) {
    return fun (...tab2) {
      return {tab1, tab2}
    }
  }
  local f = foo(10, 20, 30)
  local t = f("a", "b")
  assert(t[1].n == 3 and t[1][1] == 10)
  assert(t[2].n == 2 and t[2][1] == "a")
}

do {  -- vararg parameter is read-only
  local st, msg = load("return fun (... t) { t = 10 }")
  assert(string.find(msg, "const variable 't'"))

  local st, msg = load"""
    local fun foo (...extra) {
      return fun (...) { extra = null }
    }
  """
  assert(string.find(msg, "const variable 'extra'"))
}


do {  -- _ENV as vararg parameter
  local st, msg = load"""
    local fun aux (... _ENV) {
      global <const> a
      a = 10
    } """
  assert(string.find(msg, "const variable 'a'"))

  local fun aux (..._ENV) {
    global a; a = 10
    return a
  }
  assert(aux() == 10)

  local fun aux (... _ENV) {
    global a = 10
    return a
  }
  assert(aux() == 10)
}


do {   -- access to vararg parameter
  local fun notab (keys, t, ...v) {
    for ( _, k in pairs(keys) ) {
      assert(t[k] == v[k])
    }
    assert(t.n == v.n)
    return ...
  }

  local t = {10, 20, 30, n = 3}
  local keys = {-1, 0, 1, t.n, t.n + 1, 1.0, 1.1, "n", print, "k", "1"}
  notab(keys, t, 10, 20, 30)    -- ensure stack space
  local m = collectgarbage"count"
  notab(keys, t, 10, 20, 30)
  -- 'notab' does not create any table/object
  assert(m == collectgarbage"count")

  -- writing to the vararg table
  local fun foo (...t) {
    t[1] = t[1] + 10
    return t[1]
  }
  assert(foo(10, 30) == 20)
}

print('OK')

