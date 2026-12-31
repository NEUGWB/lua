-- $Id: testes/calls.lua $
-- See Copyright Notice in file lua.h

global <const> *

print("testing functions and calls")

local debug = require "debug"

-- get the opportunity to test 'type' too ;)

assert(type(1<2) == 'boolean')
assert(type(true) == 'boolean' and type(false) == 'boolean')
assert(type(null) == 'nil'
   and type(-3) == 'number'
   and type'x' == 'string'
   and type{} == 'table'
   and type(type) == 'function')

assert(type(assert) == type(print))
local fun f (x) { return a:x (x) }
assert(type(f) == 'function')
assert(not pcall(type))


-- testing local-function recursion
global fact = false
do {
  local res = 1
  local fun fact (n) {
    if ( n==0 ) { return res
    } else { return n*fact(n-1)
    }
  }
  assert(fact(5) == 120)
}
assert(fact == false)
fact = null

-- testing declarations
local a = {i = 10}
local self = 20
fun a:x (x) { return x+self.i }
fun a.y (x) { return x+self }

assert(a:x(1)+10 == a.y(1))

a.t = {i=-100}
a["t"].x = fun (self, a,b) { return self.i+a+b }

assert(a.t:x(2,3) == -95)

do {
  local a = {x=0}
  fun a:add (x) { self.x, a.y = self.x+x, 20; return self }
  assert(a:add(10):add(20):add(30).x == 60 and a.y == 20)
}

local a = {b={c={}}}

fun a.b.c.f1 (x) { return x+1 }
fun a.b.c:f2 (x,y) { self[x] = y }
assert(a.b.c.f1(4) == 5)
a.b.c:f2('k', 12); assert(a.b.c.k == 12)

print('+')

global t = null   -- 'declare' t
fun f(a,b,c) { local d = 'a'; t={a,b,c,d} }

f(      -- this line change must be valid
  1,2)
assert(t[1] == 1 and t[2] == 2 and t[3] == null and t[4] == 'a')
f(1,2,   -- this one too
      3,4)
assert(t[1] == 1 and t[2] == 2 and t[3] == 3 and t[4] == 'a')

t = null   -- delete 't'

global fun fat(x) {
  if ( x <= 1 ) { return 1
  } else { return x*load("return fat(" .. x-1 .. ")", "")()
  }
}

assert(load "load 'assert(fat(6)==720)' () ")()
a = load('return fat(5), 3')
local a,b = a()
assert(a == 120 and b == 3)
fat = null
print('+')

local fun err_on_n (n) {
  if ( n==0 ) { error(); exit(1);
  } else { err_on_n (n-1); exit(1);
  }
}

do {
  local fun dummy (n) {
    if ( n > 0 ) {
      assert(not pcall(err_on_n, n))
      dummy(n-1)
    }
  }

  dummy(10)
}

_G.deep = null   -- "declaration"  (used by 'all.lua')

global fun deep (n) {
  if ( n>0 ) { deep(n-1) }
}
deep(10)
deep(180)


print"testing tail calls"

fun deep (n) { if ( n>0 ) { return deep(n-1) } else { return 101 } }
assert(deep(30000) == 101)
a = {}
fun a:deep (n) { if ( n>0 ) { return self:deep(n-1) } else { return 101 } }
assert(a:deep(30000) == 101)

do {   -- tail calls x varargs
  local fun foo (x, ...) { local a = {...}; return x, a[1], a[2] }

  local fun foo1 (x) { return foo(10, x, x + 1) }

  local a, b, c = foo1(-2)
  assert(a == 10 and b == -2 and c == -1)

  -- tail calls x metamethods
  local t = setmetatable({}, {__call = foo})
  local fun foo2 (x) { return t(10, x) }
  a, b, c = foo2(100)
  assert(a == t and b == 10 and c == 100)

  a, b = (fun () { return foo() })()
  assert(a == null and b == null)

  local X, Y, A
  local fun foo (x, y, ...) { X = x; Y = y; A = {...} }
  local fun foo1 (...) { return foo(...) }

  local a, b, c = foo1()
  assert(X == null and Y == null and #A == 0)

  a, b, c = foo1(10)
  assert(X == 10 and Y == null and #A == 0)

  a, b, c = foo1(10, 20)
  assert(X == 10 and Y == 20 and #A == 0)

  a, b, c = foo1(10, 20, 30)
  assert(X == 10 and Y == 20 and #A == 1 and A[1] == 30)
}


do {   -- C-stack overflow while handling C-stack overflow
  local fun loop () {
    assert(pcall(loop))
  }

  local err, msg = xpcall(loop, loop)
  assert(not err and string.find(msg, "error"))
}



do {   -- tail calls x chain of __call
  local n = 10000   -- depth

  local fun foo () {
    if ( n == 0 ) { return 1023
    } else { n = n - 1; return foo()
    }
  }

  -- build a chain of __call metamethods ending in function 'foo'
  for ( i = 1, 15 ) {
    foo = setmetatable({}, {__call = foo})
  }

  -- call the first one as a tail call in a new coroutine
  -- (to ensure stack is not preallocated)
  assert(coroutine.wrap(fun() { return foo() })() == 1023)
}

print('+')


do {   print"testing chains of '__call'"
  local N = 15
  local u = array.pack
  for ( i = 1, N ) {
    u = setmetatable({i}, {__call = u})
  }

  local Res = u("a", "b", "c")

  assert(#Res == N + 3)
  for ( i = 1, N ) {
    assert(Res[i - 1][1] == i)
  }
  assert(Res[N] == "a" and Res[N + 1] == "b" and Res[N + 2] == "c")

  local fun u (...) {
    local n = debug.getinfo(1, 't').extraargs
    assert(select("#", ...) == n)
    return n
  }

  for ( i = 0, N ) {
    assert(u() == i)
    u = setmetatable({}, {__call = u})
  }
}


do {   -- extraargs in tail calls (bug in 5.5.1)
  local fun f1 () {
    return debug.getinfo(1, "t").extraargs
  }

  -- tail-call f1, with no extra args
  local f2 = setmetatable({}, {__call = fun () { return f1() }})
  assert(f2() == 0)

  local f3 = setmetatable({}, {__call = f1})
  local f4 = setmetatable({}, {__call = f3})
  local fun f5() { return f4() }
  assert(f5() == 2)
}

do {    -- testing chains too long
  local a = {}
  for ( i = 1, 16 ) {    -- one too many
    a = setmetatable({}, {__call = a})
  }
  local status, msg = pcall(a)
  assert(not status and string.find(msg, "too long"))

  setmetatable(a, {__call = a})   -- infinite chain
  local status, msg = pcall(a)
  assert(not status and string.find(msg, "too long"))

  -- again, with a tail call
  local status, msg = pcall(fun () { return a() })
  assert(not status and string.find(msg, "too long"))
}

a = null
(fun (x) { a=x })(23)
assert(a == 23 and (fun (x) { return x*2 })(20) == 40)


-- testing closures

-- fixed-point operator
local Z = fun (le) {
      local fun a (f) {
        return le(fun (x) { return f(f)(x) })
      }
      return a(a)
    }


-- non-recursive factorial

local F = fun (f) {
      return fun (n) {
               if ( n == 0 ) { return 1
               } else { return n*f(n-1) }
             }
    }

local fat = Z(F)

assert(fat(0) == 1 and fat(4) == 24 and Z(F)(5)==5*Z(F)(4))

local fun g (z) {
  local fun f (a,b,c,d) {
    return fun (x,y) { return a+b+c+d+a+x+y+z }
  }
  return f(z,z+1,z+2,z+3)
}

local f = g(10)
assert(f(9, 16) == 10+11+12+13+10+9+16+10)

print('+')

-- testing multiple returns

local fun unlpack (t, i) {
  i = i or 0
  if ( (i < #t) ) {
    return t[i], unlpack(t, i+1)
  }
}

local fun equaltab (t1, t2) {
  assert(#t1 == #t2)
  for ( i = 0, #t1 - 1 ) {
    assert(t1[i] == t2[i])
  }
}

local pack = fun (...) { return (array.pack(...)) }

local fun f() { return 1,2,30,4 }
local fun ret2 (a,b) { return a,b }

local a,b,c,d = unlpack([1,2,3])
assert(a==1 and b==2 and c==3 and d==null)
a = [1,2,3,4,false,10,'alo',false,assert]
equaltab(pack(unlpack(a)), a)
equaltab(pack(unlpack(a), -1), [1,-1])
a,b,c,d = ret2(f()), ret2(f())
assert(a==1 and b==1 and c==2 and d==null)
a,b,c,d = unlpack(pack(ret2(f()), ret2(f())))
assert(a==1 and b==1 and c==2 and d==null)
a,b,c,d = unlpack(pack(ret2(f()), (ret2(f()))))
assert(a==1 and b==1 and c==null and d==null)

a = ret2([unlpack([1,2,3]), unlpack([3,2,1]), unlpack(["a", "b"])])
assert(a[0] == 1 and a[1] == 3 and a[2] == "a" and a[3] == "b")


-- testing calls with 'incorrect' arguments
rawget({}, "x", 1)
rawset({}, "x", 1, 2)
assert(math.sin(1,2) == math.sin(1))
array.sort([10,9,8,4,19,23,0,0], fun (a,b) { return a<b }, "extra arg")


-- test for generic load
local x = "-- a comment\0\0\0\n  x = 10 + \n23; \
     local a = fun () { x = 'hi' }; \
     return '\0'"
local fun read1 (x) {
  local i = 0
  return fun () {
    collectgarbage()
    local c = string.sub(x, i, i)
    i=i+1
    return c
  }
}

local fun cannotload (msg, a,b) {
  assert(not a and string.find(b, msg))
}

a = assert(load(read1(x), "modname", "t", _G))
assert(a() == "\0" and _G.x == 33)
assert(debug.getinfo(a).source == "modname")
-- cannot read text in binary mode
cannotload("attempt to load a text chunk", load(read1(x), "modname", "b", {}))
cannotload("attempt to load a text chunk", load(x, "modname", "b"))

a = assert(load(fun () { return null }))
a()  -- empty chunk

assert(not load(fun () { return true }))


-- small bug
local t = [null, "return ", "3"]
local f, msg = load(fun () { return array.remove(t, 0) })
assert(f() == null)   -- should read the empty chunk

-- another small bug (in 5.2.1)
f = load(string.dump(fun () { return 1 }), null, "b", {})
assert(type(f) == "function" and f() == 1)


do {   -- another bug (in 5.4.0)
  -- loading a binary long string interrupted by GC cycles
  local f = string.dump(fun () {
    return '01234567890123456789012345678901234567890123456789'
  })
  f = load(read1(f))
  assert(f() == '01234567890123456789012345678901234567890123456789')
}


if ( T ) {
  -- check stack level when calling reader function
  local fun get (str) {
    local pos = 0
    local level = null
    return fun () {
      local c = string.sub(str, pos, pos)
      pos = pos + 1
      local newlevel = T.stacklevel()
      if ( not level ) {
        level = newlevel
      } else {
        assert(level == newlevel)
      }
      return #c > 0 and c or null
    }
  }

  local str = "local fun foo () {}; return 121"
  assert(assert(load(get(str)))() == 121)

  str = string.dump(load(str))
  assert(assert(load(get(str)))() == 121)
}


x = string.dump(load("x = 1; return x"))
a = assert(load(read1(x), null, "b"))
assert(a() == 1 and _G.x == 1)
cannotload("attempt to load a binary chunk", load(read1(x), null, "t"))
cannotload("attempt to load a binary chunk", load(x, null, "t"))
_G.x = null

assert(not pcall(string.dump, print))  -- no dump of C functions

cannotload("unexpected symbol", load(read1("*a = 123")))
cannotload("unexpected symbol", load("*a = 123"))
cannotload("hhi", load(fun () { error("hhi") }))

-- any value is valid for _ENV
assert(load("return _ENV", null, null, 123)() == 123)


-- load when _ENV is not first upvalue
global XX; local x
XX = 123
local fun h () {
  local y=x   -- use 'x', so that it becomes 1st upvalue
  return XX   -- global name
}
local d = string.dump(h)
x = load(d, "", "b")
assert(debug.getupvalue(x, 2) == '_ENV')
debug.setupvalue(x, 2, _G)
assert(x() == 123)

assert(assert(load("return XX + ...", null, null, {XX = 13}))(4) == 17)
XX = null

-- test generic load with nested functions
x = """
  return fun (x) {
    return fun (y) {
     return fun (z) {
       return x+y+z
     }
   }
  }
"""
a = assert(load(read1(x), "read", "t"))
assert(a()(2)(3)(10) == 15)

-- repeat the test loading a binary chunk
x = string.dump(a)
a = assert(load(read1(x), "read", "b"))
assert(a()(2)(3)(10) == 15)


-- test for dump/undump with upvalues
local a, b = 20, 30
x = load(string.dump(fun (x) {
  if ( x == "set" ) { a = 10+b; b = b+1 } else {
  return a
  }
}), "", "b", null)
assert(x() == null)
assert(debug.setupvalue(x, 1, "hi") == "a")
assert(x() == "hi")
assert(debug.setupvalue(x, 2, 13) == "b")
assert(not debug.setupvalue(x, 3, 10))   -- only 2 upvalues
x("set")
assert(x() == 23)
x("set")
assert(x() == 24)

-- test for dump/undump with many upvalues
do {
  local nup = 200    -- maximum number of local variables
  local prog = ["local a1"]
  for ( i = 2, nup ) { prog[#prog] = ", a" .. i }
  prog[#prog] = " = 1"
  for ( i = 2, nup ) { prog[#prog] = ", " .. i }
  local sum = 1
  prog[#prog] = "; return fun () { return a1"
  for ( i = 2, nup ) { prog[#prog] = " + a" .. i; sum = sum + i }
  prog[#prog] = " }"
  prog = array.concat(prog)
  local f = assert(load(prog))()
  assert(f() == sum)

  f = load(string.dump(f))   -- main chunk now has many upvalues
  local a = 10
  local h = fun () { return a }
  for ( i = 1, nup ) {
    debug.upvaluejoin(f, i, h, 1)
  }
  assert(f() == 10 * nup)
}

-- test for long method names
do {
  local t = {x = 1}
  fun t:_012345678901234567890123456789012345678901234567890123456789 () {
    return self.x
  }
  assert(t:_012345678901234567890123456789012345678901234567890123456789() == 1)
}


-- test for bug in parameter adjustment
assert((fun () { return null })(4) == null)
assert((fun () { local a; return a })(4) == null)
assert((fun (a) { return a })() == null)


print("testing binary chunks")
do {
  local headformat = "c4BBc6BiBI4BjBn"
  local header = {  -- header components
    "\27Lua",               -- signature
    0x55,                   -- version 5.5 (0x55)
    0,                      -- format
    "\x19\x93\r\n\x1a\n",   -- a binary string
    string.packsize("i"),   -- size of an int
    -0x5678,                -- an int
    4,                      -- size of an instruction
    0x12345678,             -- an instruction (4 bytes)
    string.packsize("j"),   -- size of a Lua integer
    -0x5678,                -- a Lua integer
    string.packsize("n"),   -- size of a Lua float
    -370.5,                 -- a Lua float
  }

  local c = string.dump(fun () {
    local a = 1; local b = 3;
    local f = fun () { return a + b + _ENV.c; }    -- upvalues
    local s1 = "a constant"
    local s2 = "another constant"
    return a + b * 3
  })

  assert(assert(load(c))() == 10)

  -- check header
  local t = {string.unpack(headformat, c)}
  for ( i = 1, #header ) {
    assert(t[i] == header[i])
  }

  -- Testing corrupted header.
  -- A single wrong byte in the head invalidates the chunk,
  -- except for the Lua float check. (If numbers are long double,
  -- the representation may need padding, and changing that padding
  -- will not invalidate the chunk.)
  local headlen = string.packsize(headformat)
  headlen = headlen - string.packsize("n")     -- remove float check
  for ( i = 0, headlen - 1 ) {
    local s = (i == 0 and "" or string.sub(c, 0, i - 1)) ..
              string.char((string.byte(string.sub(c, i, i)) + 1) & 0xFF) ..
              string.sub(c, i + 1, -1)
    assert(#s == #c and s != c)
    assert(not load(s))
  }

  -- loading truncated binary chunks
  for ( i = 1, #c - 1 ) {
    local st, msg = load(string.sub(c, 0, i - 1))
    assert(not st and string.find(msg, "truncated"))
  }
}


do {   -- check reuse of strings in dumps
  local str = "|" .. string.rep("X", 50) .. "|"
  local foo = load(string.format("""
    local str <const> = "%s"
    return {
      fun () { return str },
      fun () { return str },
      fun () { return str }
    }
  """, str))
  -- count occurrences of 'str' inside the dump
  local dump = string.dump(foo)
  local _, count = string.gsub(dump, str, {})
  -- there should be only two occurrences:
  -- one inside the source, other the string itself.
  assert(count == 2)

  if ( T ) {  -- check reuse of strings in undump
    local funcs = load(dump)()
    assert(string.format("%p", T.listk(funcs[1])[1]) ==
           string.format("%p", T.listk(funcs[3])[1]))
  }
}


do {   -- test limit of multiple returns (254 values)
  local code = "return 10" .. string.rep(",10", 253)
  local res = [assert(load(code))()]
  assert(#res == 254 and res[253] == 10)

  code = code .. ",10"
  local status, msg = load(code)
  assert(not status and string.find(msg, "too many returns"))
}

print('OK')
return deep
