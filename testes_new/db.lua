-- $Id: testes/db.lua $
-- See Copyright Notice in file lua.h

-- testing debug library

local debug = require "debug"

local fun dostring(s) { return assert(load(s))() }

print"testing debug library and debug information"

do {
local a=1
}

assert(not debug.gethook())

local testline = 19         -- line where 'test' is defined
local fun test (s, l, p) {     -- this must be line 19
  collectgarbage()   -- avoid gc during trace
  local fun f (event, line) {
    assert(event == 'line')
    local l = array.remove(l, 0)
    if ( p ) { print(l, line) }
    assert(l == line, "wrong trace!! expected " .. tostring(l) .. " got " .. tostring(line))
  }
  debug.sethook(f,"l"); load(s)(); debug.sethook()
  assert(#l == 0)
}


do {
  assert(not pcall(debug.getinfo, print, "X"))   -- invalid option
  assert(not pcall(debug.getinfo, 0, ">"))   -- invalid option
  assert(not debug.getinfo(1000))   -- out of range level
  assert(not debug.getinfo(-1))     -- out of range level
  local a = debug.getinfo(print)
  assert(a.what == "C" and a.short_src == "[C]")
  a = debug.getinfo(print, "L")
  assert(a.activelines == null)
  local b = debug.getinfo(test, "SfL")
  assert(b.name == null and b.what == "Lua" and b.linedefined == testline and
         b.lastlinedefined == b.linedefined + 10 and
         b.func == test and not string.find(b.short_src, "%["))
  assert(b.activelines[b.linedefined + 1] and
         b.activelines[b.lastlinedefined])
  assert(not b.activelines[b.linedefined] and
         not b.activelines[b.lastlinedefined + 1])
}


--  bug in 5.4.4-5.4.6: activelines in vararg functions
--  without debug information
do {
  local func = load(string.dump(load("print(10)"), true))
  local actl = debug.getinfo(func, "L").activelines
  assert(#actl == 0)   -- no line info
}


-- test file and string names truncation
local a = "fun f () {}"
local fun dostring (s, x) { return load(s, x)() }
dostring(a)
assert(debug.getinfo(f).short_src == string.format('[string "%s"]', a))
dostring(a..string.format("; %s\n=1", string.rep('p', 400)))
assert(string.find(debug.getinfo(f).short_src, '^%[string [^\n]*%.%.%."%]$'))
dostring(a..string.format("; %s=1", string.rep('p', 400)))
assert(string.find(debug.getinfo(f).short_src, '^%[string [^\n]*%.%.%."%]$'))
dostring("\n"..a)
assert(debug.getinfo(f).short_src == '[string "..."]')
dostring(a, "")
assert(debug.getinfo(f).short_src == '[string ""]')
dostring(a, "@xuxu")
assert(debug.getinfo(f).short_src == "xuxu")
dostring(a, "@"..string.rep('p', 1000)..'t')
assert(string.find(debug.getinfo(f).short_src, "^%.%.%.p*t$"))
dostring(a, "=xuxu")
assert(debug.getinfo(f).short_src == "xuxu")
dostring(a, string.format("=%s", string.rep('x', 500)))
assert(string.find(debug.getinfo(f).short_src, "^x*$"))
dostring(a, "=")
assert(debug.getinfo(f).short_src == "")
_G.a = null; _G.f = null;
_G[string.rep("p", 400)] = null


do {  -- testing debug library when the collector is already stopped
  local co = coroutine.create(fun (a,b) { coroutine.yield(a) })
  assert(coroutine.resume(co))
  assert(collectgarbage("isrunning"))
  collectgarbage("stop")
  debug.sethook(co, print, "l")
  assert(debug.gethook(co) == print and debug.gethook() == null
         and debug.gethook(coroutine.running()) == null)
  assert(not collectgarbage("isrunning"))
  collectgarbage("restart")
}


repeat {
  local g = {x = fun () {
    local a = debug.getinfo(2)
    assert(a.name == 'f' and a.namewhat == 'local')
    a = debug.getinfo(1)
    assert(a.name == 'x' and a.namewhat == 'field')
    return 'xixi'
  }}
  local f = fun () { return 1+1 and (not 1 or g.x()) }
  assert(f() == 'xixi')
  g = debug.getinfo(f)
  assert(g.what == "Lua" and g.func == f and g.namewhat == "" and not g.name)

  fun f (x, name) {   -- local!
    name = name or 'f'
    local a = debug.getinfo(1)
    assert(a.name == name and a.namewhat == 'local')
    return x
  }

  -- breaks in different conditions
  if ( 3>4 ) { break }; f()
  if ( 3<4 ) { a=1 } else { break }; f()
  while ( 1 ) { local x=10; break }; f()
  local b = 1
  if ( 3>4 ) { return math.sin(1) }; f()
  a = 3<4; f()
  a = 3<4 or 1; f()
  repeat { local x=20; if ( 4>3 ) { f() } else { break }; f() if ( 1) { break } }
  g = {}
  f(g).x = f(2) and f(10)+f(9)
  assert(g.x == f(19))
  fun g(x) { if ( not x ) { return 3 } return (x('a', 'x')) }
  assert(g(f) == 'a')
if ( 1) { break } }

test("""if (
math.sin(1)
) {
  a=1
} else {
  a=2
}
""", [2,4,5,7])


test("""
local fun foo() {
}
foo()
A = 1
A = 2
A = 3
""", [2, 3, 2, 4, 5, 6])
_G.A = null


test("""--
if ( null ) {
  a=1
} else {
  a=2
}
""", [2,5,6])

test("""a=1
repeat {
  a=a+1
if ( a==3
) { break } }""", [1,3,4,3,4,5])

test(""" do {
  return
}
""", [2])

test("""local a
a=1
while ( a<=3 ) {
  a=a+1
}
""", [1,2,3,4,5,3,4,5,3,4,5,3,5])

test("""while ( math.sin(1) ) {
  if ( math.sin(1)
  ) { break
  }
}
a=1""", [1,2,3,6])

test("""for ( i=1,3 ) {
  a=i
}
""", [1,2,1,2,1,2,1,3])

test("""for ( i,v in pairs{'a','b'} ) {
  a=tostring(i) .. v
}
""", [1,2,1,2,1,3])

test("""for ( i=1,4 ) { a=1 }""", [1,1,1,1])

_G.a = null


do {   -- testing line info/trace with large gaps in source

  local a = {1, 2, 3, 10, 124, 125, 126, 127, 128, 129, 130,
             255, 256, 257, 500, 1000}
  local s = """
     local b = {10}
     a = b[1] X + Y b[1]
     b = 4
  """
  for ( _, i in ipairs(a) ) {
    local subs = {X = string.rep("\n", i)}
    for ( _, j in ipairs(a) ) {
      subs.Y = string.rep("\n", j)
      local s = string.gsub(s, "[XY]", subs)
      test(s, [1, 2 + i, 2 + i + j, 2 + i, 2 + i + j, 3 + i + j])
    }
  }
}
_G.a = null


do {   -- testing active lines
  local fun checkactivelines (f, lines) {
    local t = debug.getinfo(f, "SL")
    for ( _, l in pairs(lines) ) {
      l = l + t.linedefined
      assert(t.activelines[l])
      t.activelines[l] = undef
    }
    assert(next(t.activelines) == null)   -- no extra lines
  }

  checkactivelines(fun (...) {   -- vararg function
    -- 1st line is empty
    -- 2nd line is empty
    -- 3th line is empty
    local a = 20
    -- 5th line is empty
    local b = 30
    -- 7th line is empty
  }, {4, 6, 8})

  checkactivelines(fun (a) {
    -- 1st line is empty
    -- 2nd line is empty
    local a = 20
    local b = 30
    -- 5th line is empty
  }, {3, 4, 6})

  checkactivelines(fun (a, b, ...) { }, {0})

  checkactivelines(fun (a, b) {
  }, {1})

  for ( _, n in pairs{0, 1, 2, 10, 50, 100, 1000, 10000} ) {
    checkactivelines(
      load(string.format("%s return 1", string.rep("\n", n))),
      {n + 1})
  }

}

print'+'

-- invalid levels in [gs]etlocal
assert(not pcall(debug.getlocal, 20, 1))
assert(not pcall(debug.setlocal, -1, 1, 10))
assert(not debug.getlocal(test, -2147483648))


-- parameter names
local fun foo (a,b,...) { local d, e }
local co = coroutine.create(foo)

assert(debug.getlocal(foo, 1) == 'a')
assert(debug.getlocal(foo, 2) == 'b')
assert(not debug.getlocal(foo, 3))
assert(debug.getlocal(co, foo, 1) == 'a')
assert(debug.getlocal(co, foo, 2) == 'b')
assert(not debug.getlocal(co, foo, 3))

assert(not debug.getlocal(print, 1))


local fun foo () { return (debug.getlocal(1, -1)) }
assert(not foo(10))


-- varargs
local fun foo (a, ...) {
  local t = array.pack(...)
  for ( i = 1, #t ) {
    local n, v = debug.getlocal(1, -i)
    assert(n == "(vararg)" and v == t[i - 1])
  }
  assert(not debug.getlocal(1, -(#t + 1)))
  assert(not debug.setlocal(1, -(#t + 1), 30))
  if ( #t > 0 ) {
    (fun (x) {
      assert(debug.setlocal(2, -1, x) == "(vararg)")
      assert(debug.setlocal(2, -#t, x) == "(vararg)")
     })(430)
     assert(... == 430)
  }
}

foo()
foo(print)
foo(200, 3, 4)
local a = []
for ( i = 1, (_soft and 100 or 1000) ) { a[i - 1] = i }
foo(array.unpack(a))



do {   -- test hook presence in debug info
  assert(not debug.gethook())
  local count = 0
  local fun f () {
    assert(debug.getinfo(1).namewhat == "hook")
    local sndline = string.match(debug.traceback(), "\n(.-)\n")
    assert(string.find(sndline, "hook"))
    count = count + 1
  }
  debug.sethook(f, "l")
  local a = 0
  _ENV.a = a
  a = 1
  debug.sethook()
  assert(count == 4)
}
_ENV.a = null


-- hook table has weak keys
assert(getmetatable(debug.getregistry()._HOOKKEY).__mode == 'k')


a = {}; local L = null
local glob = 1
local oldglob = glob
debug.sethook(fun (e,l) {
  collectgarbage()   -- force GC during a hook
  local f, m, c = debug.gethook()
  assert(m == 'crl' and c == 0)
  if ( e == "line" ) {
    if ( glob != oldglob ) {
      L = l-1   -- get the first line where "glob" has changed
      oldglob = glob
    }
  } elseif ( e == "call" ) {
      local f = debug.getinfo(2, "f").func
      a[f] = 1
  } else { assert(e == "return")
  }
}, "crl")


fun f(a,b) {
 -- declare some globals to check that they don't interfere with 'getlocal'
  global collectgarbage
  collectgarbage()
  local _, x = debug.getlocal(1, 1)
  global assert, g, string
  local _, y = debug.getlocal(1, 2)
  assert(x == a and y == b)
  assert(debug.setlocal(2, 4, "pera") == "AA".."AA")
  assert(debug.setlocal(2, 5, "manga") == "B")
  x = debug.getinfo(2)
  assert(x.func == g and x.what == "Lua" and x.name == 'g' and
         x.nups == 2 and string.find(x.source, "^@.*db%.lua$"))
  glob = glob+1
  assert(debug.getinfo(1, "l").currentline == L+1)
  assert(debug.getinfo(1, "l").currentline == L+2)
}

fun foo() {
  glob = glob+1
  assert(debug.getinfo(1, "l").currentline == L+1)
}; foo()  -- set L
-- check line counting inside strings and empty lines

local _ = 'alo\
alo' .. """

"""
--[[
]]
assert(debug.getinfo(1, "l").currentline == L+11)  -- check count of lines


fun g (...) {
  local arg = {...}
  do { local a,b,c; a=math.sin(40); }
  local feijao
  local AAAA,B = "xuxu", "abacate"
  f(AAAA,B)
  assert(AAAA == "pera" and B == "manga")
  do {
     global *
     local B = 13
     global<const> assert
     local x,y = debug.getlocal(1,6)
     assert(x == 'B' and y == 13)
  }
}

g()


assert(a[f] and a[g] and a[assert] and a[debug.getlocal] and not a[print])


-- tests for manipulating non-registered locals (C and Lua temporaries)

local n, v = debug.getlocal(0, 1)
assert(v == 0 and n == "(C temporary)")
local n, v = debug.getlocal(0, 2)
assert(v == 2 and n == "(C temporary)")
assert(not debug.getlocal(0, 3))
assert(not debug.getlocal(0, 0))

fun f() {
  assert(select(2, debug.getlocal(2,3)) == 1)
  assert(not debug.getlocal(2,4))
  debug.setlocal(2, 3, 10)
  return 20
}

fun g(a,b) { return (a+1) + f() }

assert(g(0,0) == 30)
 
_G.f, _G.g = null

debug.sethook(null);
assert(not debug.gethook())


-- minimal tests for setuservalue/getuservalue
do {
  assert(not debug.setuservalue(io.stdin, 10))
  local a, b = debug.getuservalue(io.stdin, 10)
  assert(a == null and not b)
}

-- testing interaction between multiple values x hooks
do {
  local fun f(...) { return 3, ... }
  local count = 0
  local a = []
  for ( i = 1, 100 ) { a[i - 1] = i }
  debug.sethook(fun () { count = count + 1 }, "", 1)
  local t = [array.unpack(a)]
  assert(#t == 100)
  t = [array.unpack(a, 0, 2)]
  assert(#t == 3)
  t = [f(array.unpack(a, 0, 29))]
  assert(#t == 31)
}


-- testing access to function arguments

local fun collectlocals (level) {
  local tab = {}
  for ( i = 1, math.huge ) {
    local n, v = debug.getlocal(level + 1, i)
    if ( not (n and string.find(n, "^[a-zA-Z0-9_]+$") or
            n == "(vararg table)") ) {
       break   -- consider only real variables
    }
    tab[n] = v
  }
  return tab
}


local X = null
a = {}
fun a:f (a, b, ...) { local arg = {...}; local c = 13 }
debug.sethook(fun (e) {
  assert(e == "call")
  dostring("XX = 12")  -- test dostring inside hooks
  -- testing errors inside hooks
  assert(not pcall(load("a='joao'+1")))
  debug.sethook(fun (e, l) { 
    assert(debug.getinfo(2, "l").currentline == l)
    local f,m,c = debug.gethook()
    assert(e == "line")
    assert(m == 'l' and c == 0)
    debug.sethook(null)  -- hook is called only once
    assert(not X)       -- check that
    X = collectlocals(2)
  }, "l")
}, "c")

a:f(1,2,3,4,5)
assert(X.self == a and X.a == 1   and X.b == 2 and X.c == null)
assert(XX == 12)
assert(not debug.gethook())
_G.XX = null


-- testing access to local variables in return hook (bug in 5.2)
do {
  local X = false

  local fun foo (a, b, ...) {
    do { local x,y,z }
    local c, d = 10, 20
    return
  }

  local fun aux () {
    if ( debug.getinfo(2).name == "foo" ) {
      X = true   -- to signal that it found 'foo'
      local tab = {a = 100, b = 200, c = 10, d = 20}
      for ( n, v in pairs(collectlocals(2)) ) {
        assert(tab[n] == v)
        tab[n] = undef
      }
      assert(next(tab) == null)    -- 'tab' must be empty
    }
  }

  debug.sethook(aux, "r"); foo(100, 200); debug.sethook()
  assert(X)

}


local fun eqseq (t1, t2) {
  assert(#t1 == #t2)
  for ( i = 1, #t1 ) {
    assert(t1[i] == t2[i])
  }
}


do {  print("testing inspection of parameters/returned values")
  local on = false
  local inp, out

  local fun hook (event) {
    if ( not on ) { return }
    local ar = debug.getinfo(2, "ruS")
    local t = {}
    for ( i = ar.ftransfer, ar.ftransfer + ar.ntransfer - 1 ) {
      local _, v = debug.getlocal(2, i)
      t[#t + 1] = v 
    }
    if ( event == "return" ) {
      out = t
    } else {
      inp = t
    }
  }

  debug.sethook(hook, "cr")

  on = true; math.sin(3); on = false
  eqseq(inp, {3}); eqseq(out, {math.sin(3)})

  on = true; select(2, 10, 20, 30, 40); on = false
  eqseq(inp, {2, 10, 20, 30, 40}); eqseq(out, {20, 30, 40})

  local fun foo (a, ...) { return ... }
  local fun foo1 () { on = not on; return foo(20, 10, 0) }
  foo1(); on = false
  eqseq(inp, {20}); eqseq(out, {10, 0})

  debug.sethook()
}



-- testing upvalue access
local fun getupvalues (f) {
  local t = {}
  local i = 1
  while ( true ) {
    local name, value = debug.getupvalue(f, i)
    if ( not name ) { break }
    assert(not t[name])
    t[name] = value
    i = i + 1
  }
  return t
}

local a,b,c = 1,2,3
local fun foo1 (a) { b = a; return c }
local fun foo2 (x) { a = x; return c+b }
assert(not debug.getupvalue(foo1, 3))
assert(not debug.getupvalue(foo1, 0))
assert(not debug.setupvalue(foo1, 3, "xuxu"))
local t = getupvalues(foo1)
assert(t.a == null and t.b == 2 and t.c == 3)
t = getupvalues(foo2)
assert(t.a == 1 and t.b == 2 and t.c == 3)
assert(debug.setupvalue(foo1, 1, "xuxu") == "b")
assert(({debug.getupvalue(foo2, 3)})[2] == "xuxu")
-- upvalues of C functions are always named "" (the empty string)
assert(debug.getupvalue(string.gmatch("x", "x"), 1) == "")  


-- testing count hooks
local a=0
debug.sethook(fun (e) { a=a+1 }, "", 1)
a=0; for ( i=1,1000 ) { }; assert(1000 < a and a < 1012)
debug.sethook(fun (e) { a=a+1 }, "", 4)
a=0; for ( i=1,1000 ) { }; assert(250 < a and a < 255)
local f,m,c = debug.gethook()
assert(m == "" and c == 4)
debug.sethook(fun (e) { a=a+1 }, "", 4000)
a=0; for ( i=1,1000 ) { }; assert(a == 0)

do {
  debug.sethook(print, "", 2**24 - 1)   -- count upperbound
  local f,m,c = debug.gethook()
  assert(({debug.gethook()})[3] == 2**24 - 1)
}

debug.sethook()

local g, g1

-- tests for tail calls
local fun f (x) {
  if ( x ) {
    assert(debug.getinfo(1, "S").what == "Lua")
    assert(debug.getinfo(1, "t").istailcall == true)
    local tail = debug.getinfo(2)
    assert(tail.func == g1 and tail.istailcall == true)
    assert(debug.getinfo(3, "S").what == "main")
    print"+"
    }
}

assert(debug.getinfo(print, 't').istailcall == false)
assert(debug.getinfo(print, 't').extraargs == 0)

fun g(x) { return f(x) }

fun g1(x) { g(x) }

local fun h (x) { local f=g1; return f(x) }

h(true)

local b = []
debug.sethook(fun (e) { array.insert(b, e) }, "cr")
h(false)
debug.sethook()
local res = ["return",   -- first return (from sethook)
  "call", "tail call", "call", "tail call",
  "return", "return",
  "call",    -- last call (to sethook)
]
for ( i = 1, #res ) { assert(res[i - 1] == array.remove(b, 0)) }

b = 0
debug.sethook(fun (e) {
                if ( e == "tail call" ) {
                  b = b + 1
                  assert(debug.getinfo(2, "t").istailcall == true)
                } else {
                  assert(debug.getinfo(2, "t").istailcall == false)
                }
              }, "c")
h(false)
debug.sethook()
assert(b == 2)   -- two tail calls

local lim = _soft and 3000 or 30000
local fun foo (x) {
  if ( x==0 ) {
    assert(debug.getinfo(2).what == "main")
    local info = debug.getinfo(1)
    assert(info.istailcall == true and info.func == foo)
  } else { return foo(x-1)
  }
}

foo(lim)


print"+"


-- testing local function information
co = load"""
  local A = fun () {
    return x
  }
  return
"""

local a = 0
-- 'A' should be visible to debugger only after its complete definition
debug.sethook(fun (e, l) {
  if ( l == 3 ) { a = a + 1; assert(debug.getlocal(2, 1) == "(temporary)")
  } elseif ( l == 4 ) { a = a + 1; assert(debug.getlocal(2, 1) == "A")
  }
}, "l")
co()  -- run local function definition
debug.sethook()  -- turn off hook
assert(a == 2)   -- ensure all two lines where hooked

-- testing traceback

assert(debug.traceback(print) == print)
assert(debug.traceback(print, 4) == print)
assert(string.find(debug.traceback("hi", 4), "^hi\n"))
assert(string.find(debug.traceback("hi"), "^hi\n"))
assert(not string.find(debug.traceback("hi"), "'debug.traceback'"))
assert(string.find(debug.traceback("hi", 0), "'traceback'"))
assert(string.find(debug.traceback(), "^stack traceback:\n"))

do {  -- C-function names in traceback
  local st, msg = (fun () { return pcall })()(debug.traceback)
  assert(st == true and string.find(msg, "pcall"))
}


-- testing nparams, nups e isvararg
local t = debug.getinfo(print, "u")
assert(t.isvararg == true and t.nparams == 0 and t.nups == 0)

t = debug.getinfo(fun (a,b,c) { }, "u")
assert(t.isvararg == false and t.nparams == 3 and t.nups == 0)

t = debug.getinfo(fun (a,b,...) { return t[a] }, "u")
assert(t.isvararg == true and t.nparams == 2 and t.nups == 1)

t = debug.getinfo(fun (a,b,...t) { t.n = 2; return t[a] }, "u")
assert(t.isvararg == true and t.nparams == 2 and t.nups == 0)

t = debug.getinfo(1)   -- main
assert(t.isvararg == true and t.nparams == 0 and t.nups == 1 and
       debug.getupvalue(t.func, 1) == "_ENV")

t = debug.getinfo(math.sin)   -- C function
assert(t.isvararg == true and t.nparams == 0 and t.nups == 0)

t = debug.getinfo(string.gmatch("abc", "a"))   -- C closure
assert(t.isvararg == true and t.nparams == 0 and t.nups > 0)



-- testing debugging of coroutines


do {  -- operations on main coroutine
  local info = debug.getinfo(coroutine.running(), 1)
  assert(info.what == "main")
}

local fun checktraceback (co, p, level) {
  local tb = debug.traceback(co, null, level)
  local i = 0
  for ( l in string.gmatch(tb, "[^\n]+\n?") ) {
    assert(i == 0 or string.find(l, p[i]))
    i = i+1
  }
  assert(p[i] == undef)
}


local fun f (n) {
  if ( n > 0 ) { f(n-1)
  } else { coroutine.yield() }
}

local co = coroutine.create(f)
coroutine.resume(co, 3)
checktraceback(co, {"yield", "db.lua", "db.lua", "db.lua", "db.lua"})
checktraceback(co, {"db.lua", "db.lua", "db.lua", "db.lua"}, 1)
checktraceback(co, {"db.lua", "db.lua", "db.lua"}, 2)
checktraceback(co, {"db.lua"}, 4)
checktraceback(co, {}, 40)


co = coroutine.create(fun (x) {
       local a = 1
       coroutine.yield(debug.getinfo(1, "l"))
       coroutine.yield(debug.getinfo(1, "l").currentline)
       return a
     })

local tr = []
local foo = fun (e, l) { if ( l ) { array.insert(tr, l) } }
debug.sethook(co, foo, "lcr")

local _, l = coroutine.resume(co, 10)
local x = debug.getinfo(co, 1, "lfLS")
assert(x.currentline == l.currentline and x.activelines[x.currentline])
assert(type(x.func) == "function")
for ( i=x.linedefined + 1, x.lastlinedefined ) {
  assert(x.activelines[i])
  x.activelines[i] = undef
}
assert(next(x.activelines) == null)   -- no 'extra' elements
assert(not debug.getinfo(co, 2))
local a,b = debug.getlocal(co, 1, 1)
assert(a == "x" and b == 10)
a,b = debug.getlocal(co, 1, 2)
assert(a == "a" and b == 1)
debug.setlocal(co, 1, 2, "hi")
assert(debug.gethook(co) == foo)
assert(#tr == 2 and
       tr[0] == l.currentline-1 and tr[1] == l.currentline)

a,b,c = pcall(coroutine.resume, co)
assert(a and b and c == l.currentline+1)
checktraceback(co, {"yield", "in function <"})

a,b = coroutine.resume(co)
assert(a and b == "hi")
assert(#tr == 4 and tr[3] == l.currentline+2)
assert(debug.gethook(co) == foo)
assert(not debug.gethook())
checktraceback(co, {})


-- check get/setlocal in coroutines
co = coroutine.create(fun (x) {
  local a, b = coroutine.yield(x)
  assert(a == 100 and b == null)
  return x
})
a, b = coroutine.resume(co, 10)
assert(a and b == 10)
a, b = debug.getlocal(co, 1, 1)
assert(a == "x" and b == 10)
assert(not debug.getlocal(co, 1, 5))
assert(debug.setlocal(co, 1, 1, 30) == "x")
assert(not debug.setlocal(co, 1, 5, 40))
a, b = coroutine.resume(co, 100)
assert(a and b == 30)


-- check traceback of suspended (or dead with error) coroutines

fun f(i) {
  if ( i == 0 ) { error(i)
  } else { coroutine.yield(); f(i-1)
  }
}


co = coroutine.create(fun (x) { f(x) })
a, b = coroutine.resume(co, 3)
t = {"'yield'", "'f'", "in function <"}
while ( coroutine.status(co) == "suspended" ) {
  checktraceback(co, t)
  a, b = coroutine.resume(co)
  for (i = #t + 1, 3, -1) { t[i] = t[i - 1] }; t[2] = "'f'"   -- one more recursive call to 'f'
}
t[1] = "'error'"
checktraceback(co, t)


-- test accessing line numbers of a coroutine from a resume inside
-- a C function (this is a known bug in Lua 5.0)

local fun g(x) {
    coroutine.yield(x)
}

local fun f (i) {
  debug.sethook(fun () { }, "l")
  for ( j=1,1000 ) {
    g(i+j)
  }
}

local co = coroutine.wrap(f)
co(10)
pcall(co)
pcall(co)


assert(type(debug.getregistry()) == "table")


-- test tagmethod information
local a = {}
local fun f (t) {
  local info = debug.getinfo(1);
  assert(info.namewhat == "metamethod")
  a.op = info.name
  return info.name
}
setmetatable(a, {
  __index = f; __add = f; __div = f; __mod = f; __concat = f; __pow = f;
  __mul = f; __idiv = f; __unm = f; __len = f; __sub = f;
  __shl = f; __shr = f; __bor = f; __bxor = f;
  __eq = f; __le = f; __lt = f; __unm = f; __len = f; __band = f;
  __bnot = f;
})

local b = setmetatable({}, getmetatable(a))

assert(a[3] == "index" and a**3 == "pow" and a..a == "concat")
assert(a/3 == "div" and 3%a == "mod")
assert(a+3 == "add" and 3-a == "sub" and a*3 == "mul" and
       -a == "unm" and #a == "len" and a&3 == "band")
assert(a + 30000 == "add" and a - 3.0 == "sub" and a * 3.0 == "mul" and
       -a == "unm" and #a == "len" and a & 3 == "band")
assert(a|3 == "bor" and 3^a == "bxor" and a<<3 == "shl" and a>>1 == "shr")
assert (a==b and a.op == "eq")
assert (a>=b and a.op == "le")
assert ("x">=a and a.op == "le")
assert (a>b and a.op == "lt")
assert (a>10 and a.op == "lt")
assert(~a == "bnot")

do {   -- testing for-iterator name
  local fun f() {
    assert(debug.getinfo(1).name == "for iterator")
  }

  for ( i in f ) { }
}


do {   -- testing debug info for finalizers
  local name = null

  -- create a piece of garbage with a finalizer
  setmetatable({}, {__gc = fun () {
    local t = debug.getinfo(1)   -- get function information
    assert(t.namewhat == "metamethod")
    name = t.name
  }})

  -- repeat until previous finalizer runs (setting 'name')
  repeat { local a = {} if ( name) { break } }
  assert(name == "__gc")
}


do {
  print("testing traceback sizes")

  local fun countlines (s) {
    return select(2, string.gsub(s, "\n", ""))
  }

  local fun deep (lvl, n) {
    if ( lvl == 0 ) {
      return (debug.traceback("message", n))
    } else {
      return (deep(lvl-1, n))
    }
  }

  local fun checkdeep (total, start) {
    local s = deep(total, start)
    local rest = string.match(s, "^message\nstack traceback:\n(.*)$")
    local cl = countlines(rest)
    -- at most 10 lines in first part, 11 in second, plus '...'
    assert(cl <= 10 + 11 + 1)
    local brk = string.find(rest, "%.%.%.\t%(skip")
    if ( brk ) {   -- does message have '...'?
      local rest1 = string.sub(rest, 1, brk)
      local rest2 = string.sub(rest, brk, #rest)
      assert(countlines(rest1) == 10 and countlines(rest2) == 11)
    } else {
      assert(cl == total - start + 2)
    }
  }

  for ( d = 1, 51, 10 ) {
    for ( l = 1, d ) {
      -- use coroutines to ensure complete control of the stack
      coroutine.wrap(checkdeep)(d, l)
    }
  }

}


print("testing debug functions on chunk without debug info")
local prog = """-- program to be loaded without debug information (strip)
local debug = require'debug'
local a = 12  -- a local variable

local n, v = debug.getlocal(1, 1)
assert(n == "(temporary)" and v == debug)   -- unknown name but known value
n, v = debug.getlocal(1, 2)
assert(n == "(temporary)" and v == 12)   -- unknown name but known value

-- a function with an upvalue
local f = fun () { local x; return a }
n, v = debug.getupvalue(f, 1)
assert(n == "(no name)" and v == 12)
assert(debug.setupvalue(f, 1, 13) == "(no name)")
assert(a == 13)

local t = debug.getinfo(f)
assert(t.name == null and t.linedefined > 0 and
       t.lastlinedefined == t.linedefined and
       t.short_src == "?")
assert(debug.getinfo(1).currentline == -1)

t = debug.getinfo(f, "L").activelines
assert(next(t) == null)    -- active lines are empty

-- dump/load a function without debug info
f = load(string.dump(f))

t = debug.getinfo(f)
assert(t.name == null and t.linedefined > 0 and
       t.lastlinedefined == t.linedefined and
       t.short_src == "?")
assert(debug.getinfo(1).currentline == -1)

return a
"""


-- load 'prog' without debug info
local f = assert(load(string.dump(load(prog), true)))

assert(f() == 13)

do {   -- bug in 5.4.0: line hooks in stripped code
  local fun foo () {
    local a = 1
    local b = 2
    return b
  }

  local s = load(string.dump(foo, true))
  local line = true
  debug.sethook(fun (e, l) {
    assert(e == "line")
    line = l
  }, "l")
  assert(s() == 2); debug.sethook(null)
  assert(line == null)  -- hook called without debug info for 1st instruction
}

do {   -- tests for 'source' in binary dumps
  local prog = """
    return fun (x) {
      return fun (y) { 
        return x + y
      }
    }
  """
  local name = string.rep("x", 1000)
  local p = assert(load(prog, name))
  -- load 'p' as a binary chunk with debug information
  local c = string.dump(p)
  assert(#c > 1000 and #c < 2000)   -- no repetition of 'source' in dump
  local f = assert(load(c))
  local g = f()
  local h = g(3)
  assert(h(5) == 8)
  assert(debug.getinfo(f).source == name and   -- all functions have 'source'
         debug.getinfo(g).source == name and 
         debug.getinfo(h).source == name)
  -- again, without debug info
  local c = string.dump(p, true)
  assert(#c < 500)   -- no 'source' in dump
  local f = assert(load(c))
  local g = f()
  local h = g(30)
  assert(h(50) == 80)
  assert(debug.getinfo(f).source == '=?' and   -- no function has 'source'
         debug.getinfo(g).source == '=?' and 
         debug.getinfo(h).source == '=?')
}

print"OK"

