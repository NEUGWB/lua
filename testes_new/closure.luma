-- $Id: testes/closure.lua $
-- See Copyright Notice in file lua.h

global <const> *

print "testing closures"

do {  -- bug in 5.4.7
  _ENV[true] = 10
  local fun aux () { return _ENV[1 < 2] }
  assert(aux() == 10)
  _ENV[true] = null
}


local A,B = 0,{g=10}
local fun f(x) {
  local a = {}
  for ( i=1,1000 ) {
    local y = 0
    do {
      a[i] = fun () { B.g = B.g+1; y = y+x; return y+A }
    }
  }
  local dummy = fun () { return a[A] }
  collectgarbage()
  A = 1; assert(dummy() == a[1]); A = 0;
  assert(a[1]() == x)
  assert(a[3]() == x)
  collectgarbage()
  assert(B.g == 12)
  return a
}

local a = f(10)
-- force a GC in this level
local x = {[1] = {}}   -- to detect a GC
setmetatable(x, {__mode = 'kv'})
while ( x[1] ) {   -- repeat until GC
  local a = A..A..A..A  -- create garbage
  A = A+1
}
assert(a[1]() == 20+A)
assert(a[1]() == 30+A)
assert(a[2]() == 10+A)
collectgarbage()
assert(a[2]() == 20+A)
assert(a[2]() == 30+A)
assert(a[3]() == 20+A)
assert(a[8]() == 10+A)
assert(getmetatable(x).__mode == 'kv')
assert(B.g == 19)


-- testing equality
a = {}

for ( i = 1, 5 ) {  a[i] = fun (x) { return i + a + _ENV }  }
assert(a[3] != a[4] and a[4] != a[5])

do {
  local a = fun (x) {  return math.sin(_ENV[x])  }
  local fun f() {
    return a
  }
  assert(f() == f())
}


-- testing closures with 'for' control variable
a = {}
for ( i=1,10 ) {
  a[i] = fun () { return i }
  if ( i == 3 ) { break }
}
assert(a[4] == undef)
assert(a[2]() == 2)
assert(a[3]() == 3)

a = {}
local t = {"a", "b"}
for ( i = 1, #t ) {
  local k = t[i]
  a[i] = {set = fun(x) { k=x },
          get = fun () { return i, k }}
  if ( i == 2 ) { break }
}
a[1].set(10)
local r,s = a[2].get()
assert(r == 2 and s == 'b')
r,s = a[1].get()
assert(r == 1 and s == 10)
a[2].set('a')
r,s = a[2].get()
assert(r == 2 and s == "a")


-- testing closures with 'for' control variable x break
local f
for ( i=1,3 ) {
  f = fun () { return i }
  break
}
assert(f() == 1)

for ( k = 1, #t ) {
  local v = t[k]
  f = fun () { return k, v }
  break
}
assert(({f()})[1] == 1)
assert(({f()})[2] == "a")


-- testing closure x break x return x errors

local b
fun f(x) {
  local first = 1
  while ( 1 ) {
    if ( x == 3 and not first ) { return }
    local a = 'xuxu'
    b = fun (op, y) {
          if ( op == 'set' ) {
            a = x+y
          } else {
            return a
          }
        }
    if ( x == 1 ) { do { break }
    } elseif ( x == 2 ) { return
    } else { if ( x != 3 ) { error() }
    }
    first = null
  }
}

for ( i=1,3 ) {
  f(i)
  assert(b('get') == 'xuxu')
  b('set', 10); assert(b('get') == 10+i)
  b = null
}

pcall(f, 4);
assert(b('get') == 'xuxu')
b('set', 10); assert(b('get') == 14)


local y, w
-- testing multi-level closure
fun f(x) {
  return fun (y) {
    return fun (z) { return w+x+y+z }
  }
}

y = f(10)
w = 1.345
assert(y(20)(30) == 60+w)


-- testing closures x break
do {
  local X, Y
  local a = math.sin(0)

  while ( a ) {
    local b = 10
    X = fun () { return b }   -- closure with upvalue
    if ( a ) { break }
  }
  
  do {
    local b = 20
    Y = fun () { return b }   -- closure with upvalue
  }

  -- upvalues must be different
  assert(X() == 10 and Y() == 20)
}

  
-- testing closures x repeat-until

local a = {}
local i = 1
repeat {
  local x = i
  a[i] = fun () { i = x+1; return x }
if ( i > 10 or a[i]() != x) { break } }
assert(i == 11 and a[1]() == 1 and a[3]() == 3 and i == 4)


-- testing closures created in 'then' and 'else' parts of 'if's
a = {}
for ( i = 1, 10 ) {
  if ( i % 3 == 0 ) {
    local y = 0
    a[i] = fun (x) { local t = y; y = x; return t }
  } elseif ( i % 3 == 1 ) {
    goto L1
    error'not here'
  ::L1::
    local y = 1
    a[i] = fun (x) { local t = y; y = x; return t }
  } elseif ( i % 3 == 2 ) {
    local t
    goto l4
    ::l4a:: a[i] = t; goto l4b
    error("should never be here!")
    ::l4::
    local y = 2
    t = fun (x) { local t = y; y = x; return t }
    goto l4a
    error("should never be here!")
    ::l4b::
  }
}

for ( i = 1, 10 ) {
  assert(a[i](i * 10) == i % 3 and a[i]() == i * 10)
}

print'+'


-- test for correctly closing upvalues in tail calls of vararg functions
local fun t () {
  local fun c(a,b) { assert(a=="test" and b=="OK") }
  local fun v(f, ...) { c("test", f() != 1 and "FAILED" or "OK") }
  local x = 1
  return v(fun() { return x })
}
t()


-- test for debug manipulation of upvalues
local debug = require'debug'

local foo1, foo2, foo3
do {
  local a , b, c = 3, 5, 7
  foo1 = fun () { return a+b };
  foo2 = fun () { return b+a };
  do {
    local a = 10
    foo3 = fun () { return a+b };
  }
}

assert(debug.upvalueid(foo1, 1))
assert(debug.upvalueid(foo1, 2))
assert(not debug.upvalueid(foo1, 3))
assert(debug.upvalueid(foo1, 1) == debug.upvalueid(foo2, 2))
assert(debug.upvalueid(foo1, 2) == debug.upvalueid(foo2, 1))
assert(debug.upvalueid(foo3, 1))
assert(debug.upvalueid(foo1, 1) != debug.upvalueid(foo3, 1))
assert(debug.upvalueid(foo1, 2) == debug.upvalueid(foo3, 2))

assert(debug.upvalueid(string.gmatch("x", "x"), 1) != null)

assert(foo1() == 3 + 5 and foo2() == 5 + 3)
debug.upvaluejoin(foo1, 2, foo2, 2)
assert(foo1() == 3 + 3 and foo2() == 5 + 3)
assert(foo3() == 10 + 5)
debug.upvaluejoin(foo3, 2, foo2, 1)
assert(foo3() == 10 + 5)
debug.upvaluejoin(foo3, 2, foo2, 2)
assert(foo3() == 10 + 3)

assert(not pcall(debug.upvaluejoin, foo1, 3, foo2, 1))
assert(not pcall(debug.upvaluejoin, foo1, 1, foo2, 3))
assert(not pcall(debug.upvaluejoin, foo1, 0, foo2, 1))
assert(not pcall(debug.upvaluejoin, print, 1, foo2, 1))
assert(not pcall(debug.upvaluejoin, {}, 1, foo2, 1))
assert(not pcall(debug.upvaluejoin, foo1, 1, print, 1))

print'OK'
