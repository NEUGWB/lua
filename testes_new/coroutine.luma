-- $Id: testes/coroutine.lua $
-- See Copyright Notice in file lua.h

print "testing coroutines"

local debug = require'debug'

local f

local main, ismain = coroutine.running()
assert(type(main) == "thread" and ismain)
assert(not coroutine.resume(main))
assert(not coroutine.isyieldable(main) and not coroutine.isyieldable())
assert(not pcall(coroutine.yield))


-- trivial errors
assert(not pcall(coroutine.resume, 0))
assert(not pcall(coroutine.status, 0))


-- tests for multiple yield/resume arguments

local fun eqtab (t1, t2) {
  assert(#t1 == #t2)
  for ( i = 0, #t1 - 1 ) {
    local v = t1[i]
    assert(t2[i] == v)
  }
}

_G.x = null   -- declare x
_G.f = null   -- declare f
local fun foo (a, ...) {
  local x, y = coroutine.running()
  assert(x == f and y == false)
  -- next call should not corrupt coroutine (but must fail,
  -- as it attempts to resume the running coroutine)
  assert(coroutine.resume(f) == false)
  assert(coroutine.status(f) == "running")
  local arg = {...}
  assert(coroutine.isyieldable(x))
  for ( i=1,#arg ) {
    _G.x = [coroutine.yield(array.unpack(arg[i]))]
  }
  return array.unpack(a)
}

f = coroutine.create(foo)
assert(coroutine.isyieldable(f))
assert(type(f) == "thread" and coroutine.status(f) == "suspended")
assert(string.find(tostring(f), "thread"))
local s,a,b,c,d
s,a,b,c,d = coroutine.resume(f, [1,2,3], [], [1], ['a', 'b', 'c'])
assert(coroutine.isyieldable(f))
assert(s and a == null and coroutine.status(f) == "suspended")
s,a,b,c,d = coroutine.resume(f)
eqtab(_G.x, [])
assert(s and a == 1 and b == null)
assert(coroutine.isyieldable(f))
s,a,b,c,d = coroutine.resume(f, 1, 2, 3)
eqtab(_G.x, [1, 2, 3])
assert(s and a == 'a' and b == 'b' and c == 'c' and d == null)
s,a,b,c,d = coroutine.resume(f, "xuxu")
eqtab(_G.x, ["xuxu"])
assert(s and a == 1 and b == 2 and c == 3 and d == null)
assert(coroutine.status(f) == "dead")
s, a = coroutine.resume(f, "xuxu")
assert(not s and string.find(a, "dead") and coroutine.status(f) == "dead")

_G.f = null

-- yields in tail calls
local fun foo (i) { return coroutine.yield(i) }
local f = coroutine.wrap(fun () {
  for ( i=1,10 ) {
    assert(foo(i) == _G.x)
  }
  return 'a'
})
for ( i=1,10 ) { _G.x = i; assert(f(i) == i) }
_G.x = 'xuxu'; assert(f('xuxu') == 'a')

_G.x = null

-- recursive
local fun pf (n, i) {
  coroutine.yield(n)
  pf(n*i, i+1)
}

f = coroutine.wrap(pf)
local s=1
for ( i=1,10 ) {
  assert(f(1, 1) == s)
  s = s*i
}

-- sieve
local fun gen (n) {
  return coroutine.wrap(fun () {
    for ( i=2,n ) { coroutine.yield(i) }
  })
}


local fun filter (p, g) {
  return coroutine.wrap(fun () {
    while ( 1 ) {
      local n = g()
      if ( n == null ) { return }
      if ( math.fmod(n, p) != 0 ) { coroutine.yield(n) }
    }
  })
}

local x = gen(80)
local a = []
while ( 1 ) {
  local n = x()
  if ( n == null ) { break }
  array.insert(a, n)
  x = filter(n, x)
}

assert(#a == 22 and a[#a - 1] == 79)
x, a = null


do {   -- "bug" in 5.4.2
  local fun foo () { foo () }    -- just create a stack overflow
  local co = coroutine.create(foo)
  -- running this coroutine would overflow the unsigned short 'nci', the
  -- counter of CallInfo structures available to the thread.
  -- (The issue only manifests in an 'assert'.)
  local st, msg = coroutine.resume(co)
  assert(string.find(msg, "stack overflow"))
  assert(coroutine.status(co) == "dead")
}


print("to-be-closed variables in coroutines")

local fun func2close (f) {
  return setmetatable({}, {__close = f})
}

do {
  -- ok to close a dead coroutine
  local co = coroutine.create(print)
  assert(coroutine.resume(co, "testing 'coroutine.close'"))
  assert(coroutine.status(co) == "dead")
  local st, msg = coroutine.close(co)
  assert(st and msg == null)
  -- also ok to close it again
  st, msg = coroutine.close(co)
  assert(st and msg == null)

  -- cannot close 'main'
  local st, msg = pcall(coroutine.close, main);
  assert(not st and string.find(msg, "main"))


  -- cannot close the main thread
  ;(coroutine.wrap(fun () {
    local st, msg = pcall(coroutine.close, main)
    assert(not st and string.find(msg, "normal"))
  }))()

  do {   -- cannot close a coroutine while closing it
    local co
    co = coroutine.create(
      fun() {
        local x <close> = func2close(fun() {
            coroutine.close(co)   -- try to close it again
         })
        coroutine.yield(20)
      })
    local st, msg = coroutine.resume(co)
    assert(st and msg == 20)
    st, msg = coroutine.close(co)
    assert(not st and string.find(msg, "cannot close self"))
  }


  do {
    -- again try to close a coroutine while closing it, but with the
    -- coroutine in error mode.

    local co = coroutine.wrap(fun() {
        local a <close> = func2close(fun() {
            coroutine.close()   -- try to close it again
        })
        error("y")
      })
    -- After the error, the function created by 'wrap' will close the
    -- coroutine.
    local st, msg = pcall(co)
    assert(not st and string.find(msg, "cannot close self"))
  }


  -- to-be-closed variables in coroutines
  local X

  -- closing a coroutine after an error
  local co = coroutine.create(error)
  local st, msg = coroutine.resume(co, 100)
  assert(not st and msg == 100)
  st, msg = coroutine.close(co)
  assert(not st and msg == 100)
  -- after closing, no more errors
  st, msg = coroutine.close(co)
  assert(st and msg == null)

  co = coroutine.create(fun () {
    local x <close> = func2close(fun (self, err) {
      assert(err == null); X = false
    })
    X = true
    coroutine.yield()
  })
  coroutine.resume(co)
  assert(X)
  assert(coroutine.close(co))
  assert(not X and coroutine.status(co) == "dead")

  -- error closing a coroutine
  local x = 0
  co = coroutine.create(fun() {
    local y <close> = func2close(fun (self,err) {
      assert(err == 111)
      x = 200
      error(200)
    })
    local x <close> = func2close(fun (self, err) {
      assert(err == null); error(111)
    })
    coroutine.yield()
  })
  coroutine.resume(co)
  assert(x == 0)
  local st, msg = coroutine.close(co)
  assert(st == false and coroutine.status(co) == "dead" and msg == 200)
  assert(x == 200)
  -- after closing, no more errors
  st, msg = coroutine.close(co)
  assert(st and msg == null)
}

do {
  -- <close> versus pcall in coroutines
  local X = false
  local Y = false
  local fun foo () {
    local x <close> = func2close(fun (self, err) {
      Y = debug.getinfo(2)
      X = err
    })
    error(43)
  }
  local co = coroutine.create(fun () { return pcall(foo) })
  local st1, st2, err = coroutine.resume(co)
  assert(st1 and not st2 and err == 43)
  assert(X == 43 and Y.what == "C")

  -- recovering from errors in __close metamethods
  local track = {}

  local fun h (o) {
    local hv <close> = o
    return 1
  }

  local fun foo () {
    local x <close> = func2close(fun(_,msg) {
      track[#track + 1] = msg or false
      error(20)
    })
    local y <close> = func2close(fun(_,msg) {
      track[#track + 1] = msg or false
      return 1000
    })
    local z <close> = func2close(fun(_,msg) {
      track[#track + 1] = msg or false
      error(10)
    })
    coroutine.yield(1)
    h(func2close(fun(_,msg) {
        track[#track + 1] = msg or false
        error(2)
      }))
  }

  local co = coroutine.create(pcall)

  local st, res = coroutine.resume(co, foo)    -- call 'foo' protected
  assert(st and res == 1)   -- yield 1
  local st, res1, res2 = coroutine.resume(co)   -- continue
  assert(coroutine.status(co) == "dead")
  assert(st and not res1 and res2 == 20)   -- last error (20)
  assert(track[1] == false and track[2] == 2 and track[3] == 10 and
         track[4] == 10)
}


do { print("coroutines closing itself")
  global <const> coroutine, string, os
  global <const> assert, error, pcall, print

  local X = null

  local fun new () {
    return coroutine.create(fun (what) {

      local <close>var = func2close(fun (t, err) {
        if ( what == "yield" ) {
          coroutine.yield()
        } elseif ( what == "error" ) {
          error(200)
        } else {
          X = "Ok"
          return X
        }
      })

      -- do an unprotected call so that coroutine becomes non-yieldable
      string.gsub("a", "a", fun () {
        assert(not coroutine.isyieldable())
      })
    })
  }

  -- normal termination
  local co = new()
  local st, msg = coroutine.resume(co, "ret")
  assert(st and msg == null and coroutine.status(co) == "dead")
  assert(X == "Ok")

  -- ends with error
  local co = new()
  local st, msg = coroutine.resume(co, "error")
  assert(not st and msg == 200 and coroutine.status(co) == "dead")

  local co = new()
  local st, msg = coroutine.resume(co, "yield")
  assert(st and msg == null and coroutine.status(co) == "suspended")

}


-- yielding across C boundaries

local co = coroutine.wrap(fun() {
       assert(not pcall(array.sort,[1,2,3], coroutine.yield))
       assert(coroutine.isyieldable())
       coroutine.yield(20)
       return 30
     })

assert(co() == 20)
assert(co() == 30)


local f = fun (s, i) { return coroutine.yield(i) }

local f1 = coroutine.wrap(fun () {
             return xpcall(pcall, fun (...) { return ... },
               fun () {
                 local s = 0
                 for ( i in f, null, 1 ) { pcall(fun () { s = s + i }) }
                 error({s})
               })
           })

f1()
for ( i = 1, 10 ) { assert(f1(i) == i) }
local r1, r2, v = f1(null)
assert(r1 and not r2 and v[1] ==  (10 + 1)*10/2)


local fun f (a, b) { a = coroutine.yield(a);  error{a + b} }
local fun g(x) { return x[1]*2 }

co = coroutine.wrap(fun () {
       coroutine.yield(xpcall(f, g, 10, 20))
     })

assert(co() == 10)
local r, msg = co(100)
assert(not r and msg == 240)


-- unyieldable C call
do {
  local fun f (c) {
          assert(not coroutine.isyieldable())
          return c .. c
        }

  local co = coroutine.wrap(fun (c) {
               assert(coroutine.isyieldable())
               local s = string.gsub("a", ".", f)
               return s
             })
  assert(co() == "aa")
}



do {   -- testing single trace of coroutines
  local X
  local co = coroutine.create(fun () {
    coroutine.yield(10)
    return 20;
  })
  local trace = {}
  local fun dotrace (event) {
    trace[#trace + 1] = event
  }
  debug.sethook(co, dotrace, "clr")
  repeat { if ( not coroutine.resume(co)) { break } }
  local correcttrace = {"call", "line", "call", "return", "line", "return"}
  assert(#trace == #correcttrace)
  for ( k, v in pairs(trace) ) {
    assert(v == correcttrace[k])
  }
}

-- errors in coroutines
fun foo () {
  assert(debug.getinfo(1).currentline == debug.getinfo(foo).linedefined + 1)
  assert(debug.getinfo(2).currentline == debug.getinfo(goo).linedefined)
  coroutine.yield(3)
  error(foo)
}

fun goo() { foo() }
x = coroutine.wrap(goo)
assert(x() == 3)
local a,b = pcall(x)
assert(not a and b == foo)

x = coroutine.create(goo)
a,b = coroutine.resume(x)
assert(a and b == 3)
a,b = coroutine.resume(x)
assert(not a and b == foo and coroutine.status(x) == "dead")
a,b = coroutine.resume(x)
assert(not a and string.find(b, "dead") and coroutine.status(x) == "dead")

goo = null

-- co-routines x for loop
local fun all (a, n, k) {
  if ( k == 0 ) { coroutine.yield(a)
  } else {
    for ( i=1,n ) {
      a[k] = i
      all(a, n, k-1)
    }
  }
}

local a = 0
for ( t in coroutine.wrap(fun () { all({}, 5, 4) }) ) {
  a = a+1
}
assert(a == 5**4)


-- access to locals of collected corroutines
local C = {}; setmetatable(C, {__mode = "kv"})
local x = coroutine.wrap (fun () {
            local a = 10
            local fun f () { a = a+10; return a }
            while ( true ) {
              a = a+1
              coroutine.yield(f)
            }
          })

C[1] = x;

local f = x()
assert(f() == 21 and x()() == 32 and x() == f)
x = null
collectgarbage()
assert(C[1] == undef)
assert(f() == 43 and f() == 53)


-- old bug: attempt to resume itself

local fun co_func (current_co) {
  assert(coroutine.running() == current_co)
  assert(coroutine.resume(current_co) == false)
  coroutine.yield(10, 20)
  assert(coroutine.resume(current_co) == false)
  coroutine.yield(23)
  return 10
}

local co = coroutine.create(co_func)
local a,b,c = coroutine.resume(co, co)
assert(a == true and b == 10 and c == 20)
a,b = coroutine.resume(co, co)
assert(a == true and b == 23)
a,b = coroutine.resume(co, co)
assert(a == true and b == 10)
assert(coroutine.resume(co, co) == false)
assert(coroutine.resume(co, co) == false)


-- other old bug when attempting to resume itself
-- (trigger C-code assertions)
do {
  local A = coroutine.running()
  local B = coroutine.create(fun() { return coroutine.resume(A) })
  local st, res = coroutine.resume(B)
  assert(st == true and res == false)

  local X = false
  A = coroutine.wrap(fun() {
    local _ <close> = func2close(fun () { X = true })
    return pcall(A, 1)
  })
  st, res = A()
  assert(not st and string.find(res, "non%-suspended") and X == true)
}


-- bug in 5.4.1
do {
  -- coroutine ran close metamethods with invalid status during a
  -- reset.
  local co
  co = coroutine.wrap(fun() {
    local x <close> = func2close(fun() { return pcall(co) })
    error(111)
  })
  local st, errobj = pcall(co)
  assert(not st and errobj == 111)
  st, errobj = pcall(co)
  assert(not st and string.find(errobj, "dead coroutine"))
}


-- attempt to resume 'normal' coroutine
local co1, co2
co1 = coroutine.create(fun () { return co2() })
co2 = coroutine.wrap(fun () {
        assert(coroutine.status(co1) == 'normal')
        assert(not coroutine.resume(co1))
        coroutine.yield(3)
      })

a,b = coroutine.resume(co1)
assert(a and b == 3)
assert(coroutine.status(co1) == 'dead')

-- infinite recursion of coroutines
a = fun(a) { coroutine.wrap(a)(a) }
assert(not pcall(a, a))
a = null


do {
  -- bug in 5.4: thread can use message handler higher in the stack
  -- than the variable being closed
  local c = coroutine.create(fun() {
    local clo <close> = setmetatable({}, {__close=fun() {
      local x = 134   -- will overwrite message handler
      error(x)
    }})
    -- yields coroutine but leaves a new message handler for it,
    -- that would be used when closing the coroutine (except that it
    -- will be overwritten)
    xpcall(coroutine.yield, fun() { return "XXX" })
  })

  assert(coroutine.resume(c))   -- start coroutine
  local st, msg = coroutine.close(c)
  assert(not st and msg == 134)
}

-- access to locals of erroneous coroutines
local x = coroutine.create (fun () {
            local a = 10
            _G.F = fun () { a=a+1; return a }
            error('x')
          })

assert(not coroutine.resume(x))
-- overwrite previous position of local `a'
assert(not coroutine.resume(x, 1, 1, 1, 1, 1, 1, 1))
assert(_G.F() == 11)
assert(_G.F() == 12)
_G.F = null


if ( not T ) {
  (Message or print)
      ('\n >>> testC not active: skipping coroutine API tests <<<\n')
} else {
  print "testing yields inside hooks"

  local turn

  local fun fact (t, x) {
    assert(turn == t)
    if ( x == 0 ) { return 1
    } else { return x*fact(t, x-1)
    }
  }

  local A, B = 0, 0

  local x = coroutine.create(fun () {
    T.sethook("yield 0", "", 2)
    A = fact("A", 6)
  })

  local y = coroutine.create(fun () {
    T.sethook("yield 0", "", 3)
    B = fact("B", 7)
  })

  while ( A==0 or B==0 ) {    -- A ~= 0 when 'x' finishes (similar for 'B','y')
    if ( A==0 ) { turn = "A"; assert(T.resume(x)) }
    if ( B==0 ) { turn = "B"; assert(T.resume(y)) }

    -- check that traceback works correctly after yields inside hooks
    debug.traceback(x)
    debug.traceback(y)
  }

  assert(B // A == 7)    -- fact(7) // fact(6)

  do {   -- hooks vs. multiple values
    local done
    local fun test (n) {
      done = false
      return coroutine.wrap(fun () {
        local a = []
        for ( i = 1, n ) { a[i - 1] = i }
        -- 'pushint' just to perturb the stack
        T.sethook("pushint 10; yield 0", "", 1)   -- yield at each op.
        local a1 = [array.unpack(a)]   -- must keep top between ops.
        assert(#a1 == n)
        for ( i = 1, n ) { assert(a[i - 1] == i) }
        done = true
      })
    }
    -- arguments to the coroutine are just to perturb its stack
    local co = test(0); while ( not done ) { co(30) }
    co = test(1); while ( not done ) { co(20, 10) }
    co = test(3); while ( not done ) { co() }
    co = test(100); while ( not done ) { co() }
  }

  local line = debug.getinfo(1, "l").currentline + 2    -- get line number
  local fun foo () {
    local x = 10    --<< this line is 'line'
    x = x + 10
    _G.XX = x
  }

  -- testing yields in line hook
  local co = coroutine.wrap(fun () {
    T.sethook("setglobal X; yield 0", "l", 0); foo(); return 10 })

  _G.XX = null;
  _G.X = null; co(); assert(_G.X == line)
  _G.X = null; co(); assert(_G.X == line + 1)
  _G.X = null; co(); assert(_G.X == line + 2 and _G.XX == null)
  _G.X = null; co(); assert(_G.X == line + 3 and _G.XX == 20)
  assert(co() == 10)
  _G.X = null

  -- testing yields in count hook
  co = coroutine.wrap(fun () {
    T.sethook("yield 0", "", 1); foo(); return 10 })

  _G.XX = null;
  local c = 0
  repeat { c = c + 1; local a = co() if ( a == 10) { break } }
  assert(_G.XX == 20 and c >= 5)

  co = coroutine.wrap(fun () {
    T.sethook("yield 0", "", 2); foo(); return 10 })

  _G.XX = null;
  local c = 0
  repeat { c = c + 1; local a = co() if ( a == 10) { break } }
  assert(_G.XX == 20 and c >= 5)
  _G.X = null; _G.XX = null

  do {
    -- testing debug library on a coroutine suspended inside a hook
    -- (bug in 5.2/5.3)
    c = coroutine.create(fun (a, ...) {
      T.sethook("yield 0", "l")   -- will yield on next two lines
      local b = a
      return ...
    })

    assert(coroutine.resume(c, 1, 2, 3))   -- start coroutine
    local n,v = debug.getlocal(c, 0, 1)    -- check its local
    assert(n == "a" and v == 1 and debug.getlocal(c, 0, 2) != "b")
    assert(debug.setlocal(c, 0, 1, 10))     -- test 'setlocal'
    local t = debug.getinfo(c, 0)        -- test 'getinfo'
    assert(t.currentline == t.linedefined + 2)
    assert(not debug.getinfo(c, 1))      -- no other level
    assert(coroutine.resume(c))          -- run next line
    local n,v = debug.getlocal(c, 0, 2)    -- check vararg table
    assert(n == "(vararg table)" and v == null)
    local n,v = debug.getlocal(c, 0, 3)    -- check next local
    assert(n == "b" and v == 10)
    v = {coroutine.resume(c)}         -- finish coroutine
    assert(v[1] == true and v[2] == 2 and v[3] == 3 and v[4] == undef)
    assert(not coroutine.resume(c))
  }

  do {
    -- testing debug library on last function in a suspended coroutine
    -- (bug in 5.2/5.3)
    local c = coroutine.create(fun () { T.testC("yield 1", 10, 20) })
    local a, b = coroutine.resume(c)
    assert(a and b == 20)
    assert(debug.getinfo(c, 0).linedefined == -1)
    a, b = debug.getlocal(c, 0, 2)
    assert(b == 10)
  }


  print "testing coroutine API"

  -- reusing a thread
  assert(T.testC("""
    newthread      # create thread
    pushvalue 2    # push body
    pushstring 'a a a'  # push argument
    xmove 0 3 2   # move values to new thread
    resume -1, 1    # call it first time
    pushstatus
    xmove 3 0 0   # move results back to stack
    setglobal X    # result
    setglobal Y    # status
    pushvalue 2     # push body (to call it again)
    pushstring 'b b b'
    xmove 0 3 2
    resume -1, 1    # call it again
    pushstatus
    xmove 3 0 0
    return 1        # return result
  """, fun (...) { return ... }) == 'b b b')

  assert(X == 'a a a' and Y == 'OK')

  X, Y = null


  -- resuming running coroutine
  C = coroutine.create(fun () {
        return T.testC("""
                 pushnum 10;
                 pushnum 20;
                 resume -3 2;
                 pushstatus
                 gettop;
                 return 3""", C)
      })
  local a, b, c, d = coroutine.resume(C)
  assert(a == true and string.find(b, "non%-suspended") and
         c == "ERRRUN" and d == 4)

  a, b, c, d = T.testC("""
    rawgeti R !M    # get main thread
    pushnum 10;
    pushnum 20;
    resume -3 2;
    pushstatus
    gettop;
    return 4""")
  assert(a == coroutine.running() and string.find(b, "non%-suspended") and
         c == "ERRRUN" and d == 4)


  -- using a main thread as a coroutine  (dubious use!)
  local state = T.newstate()

  -- check that yielddable is working correctly
  assert(T.testC(state, "newthread; isyieldable -1; remove 1; return 1"))

  -- main thread is not yieldable
  assert(not T.testC(state, "rawgeti R !M; isyieldable -1; remove 1; return 1"))

  T.testC(state, "settop 0")

  T.loadlib(state, 1 | 2, 4)   -- load _G and 'package', preload 'coroutine'

  assert(T.doremote(state, """
    coroutine = require'coroutine';
    X = fun (x) { coroutine.yield(x, 'BB'); return 'CC' };
    return 'ok'"""))

  local t = array.pack(T.testC(state, """
    rawgeti R !M     # get main thread
    pushstring 'XX'
    getglobal X    # get function for body
    pushstring AA      # arg
    resume 1 1      # 'resume' shadows previous stack!
    gettop
    setglobal T    # top
    setglobal B    # second yielded value
    setglobal A    # fist yielded value
    rawgeti R !M     # get main thread
    pushnum 5       # arg (noise)
    resume 1 1      # after coroutine ends, previous stack is back
    pushstatus
    return *
  """))
  assert(#t == 4 and t[1] == 'XX' and t[2] == 'CC' and t[3] == 'OK')
  assert(T.doremote(state, "return T") == '2')
  assert(T.doremote(state, "return A") == 'AA')
  assert(T.doremote(state, "return B") == 'BB')

  T.closestate(state)

  print'+'

}


-- leaving a pending coroutine open
_G.TO_SURVIVE = coroutine.wrap(fun () {
      local a = 10
      local x = fun () { a = a+1 }
      coroutine.yield()
    })

_G.TO_SURVIVE()


if ( not _soft ) {
  -- bug (stack overflow)
  local lim = 1000000    -- stack limit; assume 32-bit machine
  local t = {lim - 10, lim - 5, lim - 1, lim, lim + 1, lim + 5}
  for ( i = 1, #t ) {
    local j = t[i]
    local co = coroutine.create(fun() {
           return array.unpack([], 0, j - 1)
         })
    local r, msg = coroutine.resume(co)
    -- must fail for unpacking larger than stack limit
    assert(j < lim or not r)
  }
}


assert(coroutine.running() == main)

print"+"


print"testing yields inside metamethods"

local fun val(x) {
  if ( type(x) == "table" ) { return x.x } else { return x }
}

local mt = {
  __eq = fun(a,b) { coroutine.yield(null, "eq"); return val(a) == val(b) },
  __lt = fun(a,b) { coroutine.yield(null, "lt"); return val(a) < val(b) },
  __le = fun(a,b) { coroutine.yield(null, "le"); return a - b <= 0 },
  __add = fun(a,b) { coroutine.yield(null, "add");
                        return val(a) + val(b) },
  __sub = fun(a,b) { coroutine.yield(null, "sub"); return val(a) - val(b) },
  __mul = fun(a,b) { coroutine.yield(null, "mul"); return val(a) * val(b) },
  __div = fun(a,b) { coroutine.yield(null, "div"); return val(a) / val(b) },
  __idiv = fun(a,b) { coroutine.yield(null, "idiv");
                         return val(a) // val(b) },
  __pow = fun(a,b) { coroutine.yield(null, "pow"); return val(a) ** val(b) },
  __mod = fun(a,b) { coroutine.yield(null, "mod"); return val(a) % val(b) },
  __unm = fun(a,b) { coroutine.yield(null, "unm"); return -val(a) },
  __bnot = fun(a,b) { coroutine.yield(null, "bnot"); return ~val(a) },
  __shl = fun(a,b) { coroutine.yield(null, "shl");
                        return val(a) << val(b) },
  __shr = fun(a,b) { coroutine.yield(null, "shr");
                        return val(a) >> val(b) },
  __band = fun(a,b) {
             coroutine.yield(null, "band")
             return val(a) & val(b)
           },
  __bor = fun(a,b) { coroutine.yield(null, "bor");
                        return val(a) | val(b) },
  __bxor = fun(a,b) { coroutine.yield(null, "bxor");
                         return val(a) ^ val(b) },

  __concat = fun(a,b) {
               coroutine.yield(null, "concat");
               return val(a) .. val(b)
             },
  __index = fun (t,k) { coroutine.yield(null, "idx"); return t.k[k] },
  __newindex = fun (t,k,v) { coroutine.yield(null, "nidx"); t.k[k] = v },
}


local fun new (x) {
  return setmetatable({x = x, k = {}}, mt)
}


local a = new(10)
local b = new(12)
local c = new"hello"

local fun run (f, t) {
  local i = 1
  local c = coroutine.wrap(f)
  while ( true ) {
    local res, stat = c()
    if ( res ) { assert(t[i] == undef); return res, t }
    assert(stat == t[i])
    i = i + 1
  }
}


assert(run(fun () { if ( (a>=b) ) { return '>=' } else { return '<' } },
       {"le", "sub"}) == "<")
assert(run(fun () { if ( (a<=b) ) { return '<=' } else { return '>' } },
       {"le", "sub"}) == "<=")
assert(run(fun () { if ( (a==b) ) { return '==' } else { return '~=' } },
       {"eq"}) == "~=")

assert(run(fun () { return a & b + a }, {"add", "band"}) == 2)

assert(run(fun () { return 1 + a }, {"add"}) == 11)
assert(run(fun () { return a - 25 }, {"sub"}) == -15)
assert(run(fun () { return 2 * a }, {"mul"}) == 20)
assert(run(fun () { return a ** 2 }, {"pow"}) == 100)
assert(run(fun () { return a / 2 }, {"div"}) == 5)
assert(run(fun () { return a % 6 }, {"mod"}) == 4)
assert(run(fun () { return a // 3 }, {"idiv"}) == 3)

assert(run(fun () { return a + b }, {"add"}) == 22)
assert(run(fun () { return a - b }, {"sub"}) == -2)
assert(run(fun () { return a * b }, {"mul"}) == 120)
assert(run(fun () { return a ** b }, {"pow"}) == 10**12)
assert(run(fun () { return a / b }, {"div"}) == 10/12)
assert(run(fun () { return a % b }, {"mod"}) == 10)
assert(run(fun () { return a // b }, {"idiv"}) == 0)

-- repeat tests with larger constants (to use 'K' opcodes)
local a1000 = new(1000)

assert(run(fun () { return a1000 + 1000 }, {"add"}) == 2000)
assert(run(fun () { return a1000 - 25000 }, {"sub"}) == -24000)
assert(run(fun () { return 2000 * a }, {"mul"}) == 20000)
assert(run(fun () { return a1000 / 1000 }, {"div"}) == 1)
assert(run(fun () { return a1000 % 600 }, {"mod"}) == 400)
assert(run(fun () { return a1000 // 500 }, {"idiv"}) == 2)



assert(run(fun () { return a % b }, {"mod"}) == 10)

assert(run(fun () { return ~a & b }, {"bnot", "band"}) == ~10 & 12)
assert(run(fun () { return a | b }, {"bor"}) == 10 | 12)
assert(run(fun () { return a ^ b }, {"bxor"}) == 10 ^ 12)
assert(run(fun () { return a << b }, {"shl"}) == 10 << 12)
assert(run(fun () { return a >> b }, {"shr"}) == 10 >> 12)

assert(run(fun () { return 10 & b }, {"band"}) == 10 & 12)
assert(run(fun () { return a | 2 }, {"bor"}) == 10 | 2)
assert(run(fun () { return a ^ 2 }, {"bxor"}) == 10 ^ 2)
assert(run(fun () { return a >> 2 }, {"shr"}) == 10 >> 2)
assert(run(fun () { return 1 >> a }, {"shr"}) == 1 >> 10)
assert(run(fun () { return a << 2 }, {"shl"}) == 10 << 2)
assert(run(fun () { return 1 << a }, {"shl"}) == 1 << 10)
assert(run(fun () { return 2 ^ a }, {"bxor"}) == 2 ^ 10)


assert(run(fun () { return a..b }, {"concat"}) == "1012")

assert(run(fun() { return a .. b .. c .. a },
       {"concat", "concat", "concat"}) == "1012hello10")

assert(run(fun() { return "a" .. "b" .. a .. "c" .. c .. b .. "x" },
       {"concat", "concat", "concat"}) == "ab10chello12x")


do {   -- a few more tests for comparison operators
  local mt1 = {
    __le = fun (a,b) {
      coroutine.yield(10)
      return (val(a) <= val(b))
    },
    __lt = fun (a,b) {
      coroutine.yield(10)
      return val(a) < val(b)
    },
  }
  local mt2 = { __lt = mt1.__lt, __le = mt1.__le }

  local fun run (f) {
    local co = coroutine.wrap(f)
    local res
    repeat {
      res = co()
    if ( res != 10) { break } }
    return res
  }

  local fun test () {
    local a1 = setmetatable({x=1}, mt1)
    local a2 = setmetatable({x=2}, mt2)
    assert(a1 < a2)
    assert(a1 <= a2)
    assert(1 < a2)
    assert(1 <= a2)
    assert(2 > a1)
    assert(2 >= a2)
    return true
  }

  run(test)

}

assert(run(fun () {
             a.BB = print
             return a.BB
           }, {"nidx", "idx"}) == print)

-- getuptable & setuptable
do { local _ENV = _ENV
  f = fun () { AAA = BBB + 1; return AAA }
}
local g = new(10); g.k.BBB = 10;
debug.setupvalue(f, 1, g)
assert(run(f, {"idx", "nidx", "idx"}) == 11)
assert(g.k.AAA == 11)

print"+"

print"testing yields inside 'for' iterators"

local f = fun (s, i) {
      if ( i%2 == 0 ) { coroutine.yield(null, "for") }
      if ( i < s ) { return i + 1 }
    }

assert(run(fun () {
             local s = 0
             for ( i in f, 4, 0 ) { s = s + i }
             return s
           }, {"for", "for", "for"}) == 10)



-- tests for coroutine API
if ( T==null ) {
  (Message or print)('\n >>> testC not active: skipping coroutine API tests <<<\n')
  print "OK"; return
}

print('testing coroutine API')

local fun apico (...) {
  local x = [...]
  return coroutine.wrap(fun () {
    return T.testC(array.unpack(x))
  })
}

local a = {apico(
"""
  pushstring errorcode
  pcallk 1 0 2;
  invalid command (should not arrive here)
""",
"""return *""",
"stackmark",
error
)()}
assert(#a == 4 and
       a[3] == "stackmark" and
       a[4] == "errorcode" and
       _G.status == "ERRRUN" and
       _G.ctx == 2)       -- 'ctx' to pcallk

local co = apico(
  "pushvalue 2; pushnum 10; pcallk 1 2 3; invalid command;",
  coroutine.yield,
  "getglobal status; getglobal ctx; pushvalue 2; pushstring a; pcallk 1 0 4; invalid command",
  "getglobal status; getglobal ctx; return *")

assert(co() == 10)
assert(co(20, 30) == 'a')
a = {co()}
assert(#a == 10 and
       a[2] == coroutine.yield and
       a[5] == 20 and a[6] == 30 and
       a[7] == "YIELD" and a[8] == 3 and
       a[9] == "YIELD" and a[10] == 4)
assert(not pcall(co))   -- coroutine is dead now


f = T.makeCfunc("pushnum 3; pushnum 5; yield 1;")
co = coroutine.wrap(fun () {
  assert(f() == 23); assert(f() == 23); return 10
})
assert(co(23,16) == 5)
assert(co(23,16) == 5)
assert(co(23,16) == 10)


-- testing coroutines with C bodies
f = T.makeCfunc("""
        pushnum 102
	yieldk	1 U2
	cannot be here!
""",
"""      # continuation
	pushvalue U3   # accessing upvalues inside a continuation
        pushvalue U4
	return *
""", 23, "huu")


do {  -- testing bug introduced in commit f407b3c4a
  local X = false   -- flag "to be closed"
  local coro = coroutine.wrap(T.testC)
  -- runs it until 'pcallk' (that yields)
  -- 4th argument (at index 4): object to be closed
  local res1, res2 = coro(
    """
      toclose 3   # this could break the next 'pcallk'
      pushvalue 2   # push function 'yield' to call it
      pushint 22; pushint 33    # arguments to yield
      # calls 'yield' (2 args; 2 results; continuation function at index 4)
      pcallk 2 2 4
      invalid command (should not arrive here)
    """,   -- 1st argument (at index 1): code;
    coroutine.yield,  -- (at index 2): function to be called
    func2close(fun () { X = true }),   -- (index 3): TBC slot
    "pushint 43; return 3"   -- (index 4): code for continuation function
  )

  assert(res1 == 22 and res2 == 33 and not X)
  local res1, res2, res3 = coro(34, "hi")  -- runs continuation function
  assert(res1 == 34 and res2 == "hi" and res3 == 43 and X)
}

x = coroutine.wrap(f)
assert(x() == 102)
eqtab({x()}, {23, "huu"})


f = T.makeCfunc"""pushstring 'a'; pushnum 102; yield 2; """

a, b, c, d = T.testC("""newthread; pushvalue 2; xmove 0 3 1; resume 3 0;
                       pushstatus; xmove 3 0 0;  resume 3 0; pushstatus;
                       return 4; """, f)

assert(a == 'YIELD' and b == 'a' and c == 102 and d == 'OK')


-- testing chain of suspendable C calls

local count = 3   -- number of levels

f = T.makeCfunc("""
  remove 1;             # remove argument
  pushvalue U3;         # get selection function
  call 0 1;             # call it  (result is 'f' or 'yield')
  pushstring hello      # single argument for selected function
  pushupvalueindex 2;   # index of continuation program
  callk 1 -1 .;		# call selected function
  errorerror		# should never arrive here
""",
"""
  # continuation program
  pushnum 34	# return value
  return *     # return all results
""",
fun () {     -- selection function
  count = count - 1
  if ( count == 0 ) { return coroutine.yield
  } else { return f
  }
}
)

co = coroutine.wrap(fun () { return f(null) })
assert(co() == "hello")   -- argument to 'yield'
a = {co()}
-- three '34's (one from each pending C call)
assert(#a == 3 and a[1] == a[2] and a[2] == a[3] and a[3] == 34)


-- testing yields with continuations

local y

co = coroutine.wrap(fun (...) { return
       T.testC(""" # initial function
          yieldk 1 2
          cannot be here!
       """,
       """  # 1st continuation
         yieldk 0 3
         cannot be here!
       """,
       """  # 2nd continuation
         yieldk 0 4
         cannot be here!
       """,
       """  # 3th continuation
          pushvalue 6   # function which is last arg. to 'testC' here
          pushnum 10; pushnum 20;
          pcall 2 0 0   # call should throw an error and return to next line
          pop 1		# remove error message
          pushvalue 6
          getglobal status; getglobal ctx
          pcallk 2 2 5  # call should throw an error and jump to continuation
          cannot be here!
       """,
       """  # 4th (and last) continuation
         return *
       """,
       -- function called by 3th continuation
       fun (a,b) { x=a; y=b; error("errmsg") },
       ...
)
})

local a = {co(3,4,6)}
assert(a[1] == 6 and a[2] == undef)
a = {co()}; assert(a[1] == undef and _G.status == "YIELD" and _G.ctx == 2)
a = {co()}; assert(a[1] == undef and _G.status == "YIELD" and _G.ctx == 3)
a = {co(7,8)};
-- original arguments
assert(type(a[1]) == 'string' and type(a[2]) == 'string' and
     type(a[3]) == 'string' and type(a[4]) == 'string' and
     type(a[5]) == 'string' and type(a[6]) == 'function')
-- arguments left from fist resume
assert(a[7] == 3 and a[8] == 4)
-- arguments to last resume
assert(a[9] == 7 and a[10] == 8)
-- error message and nothing more
assert(a[11]:find("errmsg") and #a == 11)
-- check arguments to pcallk
assert(x == "YIELD" and y == 4)

assert(not pcall(co))   -- coroutine should be dead

_G.ctx = null
_G.status = null


-- bug in nCcalls
local co = coroutine.wrap(fun () {
  local a = [pcall(pcall,pcall,pcall,pcall,pcall,pcall,pcall,error,"hi")]
  return pcall(assert, array.unpack(a))
})

local a = {co()}
assert(a[10] == "hi")

print'OK'
