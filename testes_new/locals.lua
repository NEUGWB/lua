-- $Id: testes/locals.lua $
-- See Copyright Notice in file lua.h

global <const> *

print('testing local variables and environments')

local debug = require"debug"

local tracegc = require"tracegc"


-- bug in 5.1:

local fun f(x) { x = null; return x }
assert(f(10) == null)

local fun f() { local x; return x }
assert(f(10) == null)

local fun f(x) { x = null; local y; return x, y }
assert(f(10) == null and select(2, f(20)) == null)

do {
  local i = 10
  do { local i = 100; assert(i==100) }
  do { local i = 1000; assert(i==1000) }
  assert(i == 10)
  if ( i != 10 ) {
    local i = 20
  } else {
    local i = 30
    assert(i == 30)
  }
}



f = null

local f
local x = 1

do {
  global a; a = null
  load('local a = {}')()
  assert(a == null)
}

fun f (a) {
  local _1, _2, _3, _4, _5
  local _6, _7, _8, _9, _10
  local x = 3
  local b = a
  local c,d = a,b
  if ( (d == b) ) {
    local x = 'q'
    x = b
    assert(x == 2)
  } else {
    assert(null)
  }
  assert(x == 3)
  local f = 10
}

local b=10
local a; repeat { local b; a,b=1,2; assert(a+1==b); if ( a+b==3) { break } }


assert(x == 1)

f(2)
assert(type(f) == 'function')


local fun getenv (f) {
  local a,b = debug.getupvalue(f, 1)
  assert(a == '_ENV')
  return b
}

-- test for global table of loaded chunks
assert(getenv(load"a=3") == _G)
local c = {}; local f = load("a = 3", null, null, c)
assert(getenv(f) == c)
assert(c.a == null)
f()
assert(c.a == 3)

-- old test for limits for special instructions
do {
  local i = 2
  local p = 4    -- p == 2^i
  repeat {
    for ( j=-3,3 ) {
      assert(load(string.format("""local a=%s;
                                        a=a+%s;
                                        assert(a ==2**%s)""", j, p-j, i), '')) ()
      assert(load(string.format("""local a=%s;
                                        a=a-%s;
                                        assert(a==-2**%s)""", -j, p-j, i), '')) ()
      assert(load(string.format("""local a,b=0,%s;
                                        a=b-%s;
                                        assert(a==-2**%s)""", -j, p-j, i), '')) ()
    }
    p = 2 * p;  i = i + 1
  if ( p <= 0
) { break } }}

print'+'


if ( rawget(_G, "T") ) {
  -- testing clearing of dead elements from tables
  collectgarbage("stop")   -- stop GC
  local a = {[{}] = 4, [3] = 0, alo = 1,
             a1234567890123456789012345678901234567890 = 10}

  local t = T.querytab(a)

  for ( k,_ in pairs(a) ) { a[k] = undef }
  collectgarbage()   -- restore GC and collect dead fields in 'a'
  for ( i=0,t-1 ) {
    local k = querytab(a, i)
    assert(k == null or type(k) == 'number' or k == 'alo')
  }

  -- testing allocation errors during table insertions
  local a = {}
  local fun additems () {
    a.x = true; a.y = true; a.z = true
    a[1] = true
    a[2] = true
  }
  for ( i = 1, math.huge ) {
    T.alloccount(i)
    local st, msg = pcall(additems)
    T.alloccount()
    local count = 0
    for ( k, v in pairs(a) ) {
      assert(a[k] == v)
      count = count + 1
    }
    if ( st ) { assert(count == 5); break }
  }
}


-- testing lexical environments

assert(_ENV == _G)

do {
local dummy
local _ENV = (fun (...) { return ... })(_G, dummy)   -- {

do { local _ENV = {assert=assert}; assert(true) }
local mt = {_G = _G}
local foo,x
global A; A = false    -- "declare" A
do { local _ENV = mt
  fun foo (x) {
    A = x
    do { local _ENV =  _G; A = 1000 }
    return fun (x) { return A .. x }
  }
}
assert(getenv(foo) == mt)
x = foo('hi'); assert(mt.A == 'hi' and A == 1000)
assert(x('*') == mt.A .. '*')

do { local _ENV = {assert=assert, A=10};
  do { local _ENV = {assert=assert, A=20};
    assert(A==20);x=A
  }
  assert(A==10 and x==20)
}
assert(x==20)

A = null


do {   print("testing local constants")
  global assert<const>, load, string, X
  X = 1   -- not a constant
  local a<const>, b, c<const> = 10, 20, 30
  b = a + c + b    -- 'b' is not constant
  assert(a == 10 and b == 60 and c == 30)

  local fun checkro (name, code) {
    local st, msg = load(code)
    local gab = string.format("attempt to assign to const variable '%s'", name)
    assert(not st and string.find(msg, gab))
  }

  checkro("y", "local x, y <const>, z = 10, 20, 30; x = 11; y = 12")
  checkro("x", "local x <const>, y, z <const> = 10, 20, 30; x = 11")
  checkro("z", "local x <const>, y, z <const> = 10, 20, 30; y = 10; z = 11")
  checkro("foo", "local<const> foo = 10; fun foo() {}")
  checkro("foo", "local<const> foo <const> = {}; fun foo() {}")
  checkro("foo", "global<const> foo <const>; fun foo() {}")
  checkro("XX", "global XX <const>; XX = 10")
  checkro("XX", "local _ENV; global XX <const>; XX = 10")

  checkro("z", """
    local a, z <const>, b = 10;
    fun foo() { a = 20; z = 32; }
  """)

  checkro("var1", """
    local a, var1 <const> = 10;
    fun foo() { a = 20; z = fun () { var1 = 12; }  }
  """)

  checkro("var1", """
    global a, var1 <const>, z;
    local fun foo() { a = 20; z = fun () { var1 = 12; }  }
  """)
}



print"testing to-be-closed variables"


do {
  local st, msg = load("local <close> a, b")
  assert(not st and string.find(msg, "multiple"))

  local st, msg = load("local a<close>, b<close>")
  assert(not st and string.find(msg, "multiple"))
}

local fun stack(n) { n = ((n == 0) or stack(n - 1)) }

local fun func2close (f, x, y) {
  local obj = setmetatable({}, {__close = f})
  if ( x ) {
    return x, obj, y
  } else {
    return obj
  }
}


do {
  local a = {}
  do {
    local b <close> = false   -- not to be closed
    local x <close> = setmetatable({"x"}, {__close = fun (self) {
                                                   a[#a + 1] = self[1] }})
    local w, y <close>, z = func2close(fun (self, err) {
                                assert(err == null); a[#a + 1] = "y"
                              }, 10, 20)
    local c <close> = null  -- not to be closed
    a[#a + 1] = "in"
    assert(w == 10 and z == 20)
  }
  a[#a + 1] = "out"
  assert(a[1] == "in" and a[2] == "y" and a[3] == "x" and a[4] == "out")
}

do {
  local X = false

  local x, closescope = func2close(fun (_, msg) {
    stack(10);
    assert(msg == null)
    X = true
  }, 100)
  assert(x == 100);  x = 101;   -- 'x' is not read-only

  -- closing functions do not corrupt returning values
  local fun foo (x) {
    local _ <close> = closescope
    return x, X, 23
  }

  local a, b, c = foo(1.5)
  assert(a == 1.5 and b == false and c == 23 and X == true)

  X = false
  foo = fun (x) {
    local _<close> = func2close(fun (_, msg) {
      -- without errors, enclosing function should be still active when
      -- __close is called
      assert(debug.getinfo(2).name == "foo")
      assert(msg == null)
    })
    local  _<close> = closescope
    local y = 15
    return y
  }

  assert(foo() == 15 and X == true)

  X = false
  foo = fun () {
    local x <close> = closescope
    return x
  }

  assert(foo() == closescope and X == true)

}


do {  -- testing presence of second argument
  local fun foo (howtoclose, obj, n) {
    local ca   -- copy of 'a' visible inside its close metamethod
    do {
      local a <close> = func2close(fun (...t) {
        assert(select("#", ...) == n)
        assert(t.n == n and t[1] == ca and (t.n < 2 or t[2] == obj))
        ca = 15   -- final value to be returned if howtoclose=="scope"
      })
      ca = a
      if ( howtoclose == "ret" ) { return obj  -- 'a' closed by return
      } elseif ( howtoclose == "err" ) { error(obj)  -- 'a' closed by error
      }
    }   -- 'a' closed by end of scope
    return ca   -- ca now should be 15
  }
  -- with no errors, closing methods receive no extra argument
  assert(foo("scope", null, 1) == 15)  -- close by end of scope
  assert(foo("ret", 32, 1) == 32)     -- close by return
  -- with errors, they do
  local st, msg = pcall(foo, "err", 23, 2)   -- close by error
  assert(not st and msg == 23)
}


-- testing to-be-closed x compile-time constants
-- (there were some bugs here in Lua 5.4-rc3, due to a confusion
-- between compile levels and stack levels of variables)
do {
  local flag = false
  local x = setmetatable({},
    {__close = fun() { assert(flag == false); flag = true }})
  local y <const> = null
  local z <const> = null
  do {
      local a <close> = x
  }
  assert(flag)   -- 'x' must be closed here
}

do {
  -- similar problem, but with implicit close in for loops
  local flag = false
  local x = setmetatable({},
    {__close = fun () { assert(flag == false); flag = true }})
  -- return an empty iterator, nil, nil, and 'x' to be closed
  local fun a () {
    return (fun () { return null }), null, null, x
  }
  local v <const> = 1
  local w <const> = 1
  local x <const> = 1
  local y <const> = 1
  local z <const> = 1
  for ( k in a() ) {
      a = k
  }    -- ending the loop must close 'x'
  assert(flag)   -- 'x' must be closed here
}



do {
  -- calls cannot be tail in the scope of to-be-closed variables
  local X, Y
  local fun foo () {
    local _ <close> = func2close(fun () { Y = 10 })
    assert(X == true and Y == null)    -- 'X' not closed yet
    return 1,2,3
  }

  local fun bar () {
    local _ <close> = func2close(fun () { X = false })
    X = true
    do {
      return foo()    -- not a tail call!
    }
  }

  local a, b, c, d = bar()
  assert(a == 1 and b == 2 and c == 3 and X == false and Y == 10 and d == null)
}


do {
  -- bug in 5.4.3: previous condition (calls cannot be tail in the
  -- scope of to-be-closed variables) must be valid for tbc variables
  -- created by 'for' loops.

  local closed = false

  local fun foo () {
    return fun () { return true }, 0, 0,
           func2close(fun () { closed = true })
  }

  local fun tail() { return closed }

  local fun foo1 () {
    for ( k in foo() ) { return tail() }
  }

  assert(foo1() == false)
  assert(closed == true)
}


do {
  -- bug in 5.4.4: 'break' may generate wrong 'close' instruction when
  -- leaving a loop block.

  local closed = false

  local o1 = setmetatable({}, {__close=fun() { closed = true }})

  local fun test() {
    for ( k, v in next, {}, null, o1 ) {
      local fun f() { return k }   -- create an upvalue
      break
    }
    assert(closed)
  }

  test()
}


do { print("testing errors in __close")

  -- original error is in __close
  local fun foo () {

    local x <close> =
      func2close(fun (self, msg) {
        assert(string.find(msg, "@y"))
        error("@x")
      })

    local x1 <close> =
      func2close(fun (self, msg) {
        assert(string.find(msg, "@y"))
      })

    local gc <close> = func2close(fun () { collectgarbage() })

    local y <close> =
      func2close(fun (self, msg) {
        assert(string.find(msg, "@z"))  -- error in 'z'
        error("@y")
      })

    local z <close> =
      func2close(fun (self, msg) {
        assert(msg == null)
        error("@z")
      })

    return 200
  }

  local stat, msg = pcall(foo, false)
  assert(string.find(msg, "@x"))


  -- original error not in __close
  local fun foo () {

    local x <close> =
      func2close(fun (self, msg) {
        -- after error, 'foo' was discarded, so caller now
        -- must be 'pcall'
        assert(debug.getinfo(2).name == "pcall")
        assert(string.find(msg, "@x1"))
      })

    local x1 <close> =
      func2close(fun (self, msg) {
        assert(debug.getinfo(2).name == "pcall")
        assert(string.find(msg, "@y"))
        error("@x1")
      })

    local gc <close> = func2close(fun () { collectgarbage() })

    local y <close> =
      func2close(fun (self, msg) {
        assert(debug.getinfo(2).name == "pcall")
        assert(string.find(msg, "@z"))
        error("@y")
      })

    local first = true
    local z <close> =
      func2close(fun (self, msg) {
        assert(debug.getinfo(2).name == "pcall")
        -- 'z' close is called once
        assert(first and msg == 4)
        first = false
        error("@z")
      })

    error(4)    -- original error
  }

  local stat, msg = pcall(foo, true)
  assert(string.find(msg, "@x1"))

  -- error leaving a block
  local fun foo (...) {
    do {
      local x1 <close> =
        func2close(fun (self, msg) {
          assert(string.find(msg, "@X"))
          error("@Y")
        })

      local x123 <close> =
        func2close(fun (_, msg) {
          assert(msg == null)
          error("@X")
        })
    }
    os.exit(false)    -- should not run
  }

  local st, msg = xpcall(foo, debug.traceback)
  assert(string.match(msg, "^[^ ]* @Y"))

  -- error in toclose in vararg function
  local fun foo (...) {
    local x123 <close> = func2close(fun () { error("@x123") })
  }

  local st, msg = xpcall(foo, debug.traceback)
  assert(string.match(msg, "^[^ ]* @x123"))
  assert(string.find(msg, "in metamethod 'close'"))
}


do {   -- errors due to non-closable values
  local fun foo () {
    local x <close> = {}
    os.exit(false)    -- should not run
  }
  local stat, msg = pcall(foo)
  assert(not stat and
    string.find(msg, "variable 'x' got a non%-closable value"))

  local fun foo () {
    local xyz <close> = setmetatable({}, {__close = print})
    getmetatable(xyz).__close = null   -- remove metamethod
  }
  local stat, msg = pcall(foo)
  assert(not stat and string.find(msg, "metamethod 'close'"))

  local fun foo () {
    local a1 <close> = func2close(fun (_, msg) {
      assert(string.find(msg, "number value"))
      error(12)
    })
    local a2 <close> = setmetatable({}, {__close = print})
    local a3 <close> = func2close(fun (_, msg) {
      assert(msg == null)
      error(123)
    })
    getmetatable(a2).__close = 4   -- invalidate metamethod
  }
  local stat, msg = pcall(foo)
  assert(not stat and msg == 12)
}


do {    -- assertion fail in 5.5.1
  local fun foo () {
    local x<close> = setmetatable({}, {__close = 0})
    setmetatable(x, {})
    -- when closing, 'callclosemethod' was using the special nil value
    -- LUA_VEMPTY straight from the empty table
  }
  local stat, msg = pcall(foo)
  assert(not stat and string.find(msg, "attempt to call a nil value"))
}


do {   -- tbc inside close methods
  local track = {}
  local fun foo () {
    local x <close> = func2close(fun () {
      local xx <close> = func2close(fun (_, msg) {
        assert(msg == null)
        track[#track + 1] = "xx"
      })
      track[#track + 1] = "x"
    })
    track[#track + 1] = "foo"
    return 20, 30, 40
  }
  local a, b, c, d = foo()
  assert(a == 20 and b == 30 and c == 40 and d == null)
  assert(track[1] == "foo" and track[2] == "x" and track[3] == "xx")

  -- again, with errors
  local track = {}
  local fun foo () {
    local x0 <close> = func2close(fun (_, msg) {
      assert(msg == 202)
        track[#track + 1] = "x0"
    })
    local x <close> = func2close(fun () {
      local xx <close> = func2close(fun (_, msg) {
        assert(msg == 101)
        track[#track + 1] = "xx"
        error(202)
      })
      track[#track + 1] = "x"
      error(101)
    })
    track[#track + 1] = "foo"
    return 20, 30, 40
  }
  local st, msg = pcall(foo)
  assert(not st and msg == 202)
  assert(track[1] == "foo" and track[2] == "x" and track[3] == "xx" and
         track[4] == "x0")
}


local fun checktable (t1, t2) {
  assert(#t1 == #t2)
  for ( i = 0, #t1 - 1 ) {
    assert(t1[i] == t2[i])
  }
}


do {    -- test for tbc variable high in the stack

   -- function to force a stack overflow
  local fun overflow (n) {
    overflow(n + 1)
  }

  -- error handler will create tbc variable handling a stack overflow,
  -- high in the stack
  local fun errorh (m) {
    assert(string.find(m, "stack overflow"))
    local x <close> = func2close(fun (o) { o[1] = 10 })
    return x
  }

  local flag
  local st, obj
  -- run test in a coroutine so as not to swell the main stack
  local co = coroutine.wrap(fun () {
    -- tbc variable down the stack
    local y <close> = func2close(fun (obj, msg) {
      assert(msg == null)
      obj[1] = 100
      flag = obj
    })
    tracegc.stop()
    st, obj = xpcall(overflow, errorh, 0)
    tracegc.start()
  })
  co()
  assert(not st and obj[1] == 10 and flag[1] == 100)
}


if ( rawget(_G, "T") ) {

  do {
    -- bug in 5.4.3
    -- 'lua_settop' may use a pointer to stack invalidated by 'luaF_close'

    -- reduce stack size
    collectgarbage(); collectgarbage(); collectgarbage()

    -- force a stack reallocation
    local fun loop (n) {
      if ( n < 400 ) { loop(n + 1) }
    }

    -- close metamethod will reallocate the stack
    local o = setmetatable({}, {__close = fun () { loop(0) }})

    local script = """toclose 2; settop 1; return 1"""

    assert(T.testC(script, o) == script)

  }


  -- memory error inside closing function
  local fun foo () {
    local y <close> = func2close(fun () { T.alloccount() })
    local x <close> = setmetatable({}, {__close = fun () {
      T.alloccount(0); local x = {}   -- force a memory error
    }})
    error(1000)   -- common error inside the function's body
  }

  stack(5)    -- ensure a minimal number of CI structures

  -- despite memory error, 'y' will be executed and
  -- memory limit will be lifted
  local _, msg = pcall(foo)
  assert(msg == "not enough memory")

  local closemsg
  local close = func2close(fun (self, msg) {
    T.alloccount()
    closemsg = msg
  })

  -- set a memory limit and return a closing object to remove the limit
  local fun enter (count) {
    stack(10)   -- reserve some stack space
    T.alloccount(count)
    closemsg = null
    return close
  }

  local fun test () {
    local x <close> = enter(0)   -- set a memory limit
    local y = {}    -- raise a memory error
  }

  local _, msg = pcall(test)
  assert(msg == "not enough memory" and closemsg == "not enough memory")


  -- repeat test with extra closing upvalues
  local fun test () {
    local xxx <close> = func2close(fun (self, msg) {
      assert(msg == "not enough memory");
      error(1000)   -- raise another error
    })
    local xx <close> = func2close(fun (self, msg) {
      assert(msg == "not enough memory");
    })
    local x <close> = enter(0)   -- set a memory limit
    local y = {}   -- raise a memory error
  }

  local _, msg = pcall(test)
  assert(msg == 1000 and closemsg == "not enough memory")

  do {    -- testing 'toclose' in C string buffer
    collectgarbage()
    local s = string.rep('a', 10000)    -- large string
    local m = T.totalmem()
    collectgarbage("stop")
    s = string.upper(s)    -- allocate buffer + new string (10K each)
    -- ensure buffer was deallocated
    assert(T.totalmem() - m <= 11000)
    collectgarbage("restart")
  }

  do {   -- now some tests for freeing buffer in case of errors
    local lim = 10000           -- some size larger than the static buffer
    local extra = 2000          -- some extra memory (for callinfo, etc.)

    local s = string.rep("a", lim)

    -- concat this table needs two buffer resizes (one for each 's')
    local a = [s, s]

    collectgarbage(); collectgarbage()

    local m = T.totalmem()
    collectgarbage("stop")

    -- error in the first buffer allocation
    T. totalmem(m + extra)
    assert(not pcall(table.concat, a))
    -- first buffer was not even allocated
    assert(T.totalmem() - m <= extra)

    -- error in the second buffer allocation
    T. totalmem(m + lim + extra)
    assert(not pcall(table.concat, a))
    -- first buffer was released by 'toclose'
    assert(T.totalmem() - m <= extra)

    -- userdata, buffer, final string
    T.totalmem(m + 2*lim + extra)
    assert(#array.concat(a) == 2*lim)

    T.totalmem(0)     -- remove memory limit
    collectgarbage("restart")

    print'+'
  }


  do {
    -- '__close' vs. return hooks in C functions
    local trace = []

    local fun hook (event) {
      trace[#trace] = event .. " " .. (debug.getinfo(2).name or "?")
    }

    -- create tbc variables to be used by C function
    local x = func2close(fun (_,msg) {
      trace[#trace] = "x"
    })

    local y = func2close(fun (_,msg) {
      trace[#trace] = "y"
    })

    debug.sethook(hook, "r")
    local t = [T.testC("""
       toclose 2      # x
       pushnum 10
       pushint 20
       toclose 3      # y
       return 2
    """, x, y)]
    debug.sethook()

    -- hooks ran before return hook from 'testC'
    checktable(trace, ["return sethook", "y", "return ?", "x", "return ?", "return testC"])
    -- results are correct
    checktable(t, [10, 20])
  }
}


do {   -- '__close' vs. return hooks in Lua functions
  local trace = []

  local fun hook (event) {
    trace[#trace] = event .. " " .. debug.getinfo(2).name
  }

  local fun foo (...) {
    local x <close> = func2close(fun (_,msg) {
      trace[#trace] = "x"
    })

    local y <close> = func2close(fun (_,msg) {
      debug.sethook(hook, "r")
    })

    return ...
  }

  local t = [foo(10,20,30)]
  debug.sethook()
  checktable(t, [10, 20, 30])
  checktable(trace, ["return sethook", "return close", "x", "return close", "return foo"])
}


print "to-be-closed variables in coroutines"

do {
  -- yielding inside closing metamethods

  local trace = []
  local co = coroutine.wrap(fun () {

    trace[#trace] = "nowX"

    -- will be closed after 'y'
    local x <close> = func2close(fun (_, msg) {
      assert(msg == null)
      trace[#trace] = "x1"
      coroutine.yield("x")
      trace[#trace] = "x2"
    })

    return pcall(fun () {
      do {   -- 'z' will be closed first
        local z <close> = func2close(fun (_, msg) {
          assert(msg == null)
          trace[#trace] = "z1"
          coroutine.yield("z")
          trace[#trace] = "z2"
        })
      }

      trace[#trace] = "nowY"

      -- will be closed after 'z'
      local y <close> = func2close(fun(_, msg) {
        assert(msg == null)
        trace[#trace] = "y1"
        coroutine.yield("y")
        trace[#trace] = "y2"
      })

      return 10, 20, 30
    })
  })

  assert(co() == "z")
  assert(co() == "y")
  assert(co() == "x")
  checktable([co()], [true, 10, 20, 30])
  checktable(trace, ["nowX", "z1", "z2", "nowY", "y1", "y2", "x1", "x2"])

}


do {
  -- yielding inside closing metamethods while returning
  -- (bug in 5.4.3)

  local extrares    -- result from extra yield (if any)

  local fun check (body, extra, ...t) {
    local co = coroutine.wrap(body)
    if ( extra ) {
      extrares = co()    -- runs until first (extra) yield
    }
    local res = array.pack(co())   -- runs until "regular" yield
    -- regular yield will yield all values passed to the close function;
    -- without errors, that is only the object being closed.
    assert(#res == 1 and type(res[0]) == "table")
    local res2 = array.pack(co())   -- runs until end of function
    assert(#res2 == t.n)
    for ( i = 0, t.n - 1 ) {
      if ( t[i + 1] == "x" ) {
        assert(res2[i] == res[0])    -- value that was closed
      } else {
        assert(res2[i] == t[i + 1])
      }
    }
  }

  local fun foo () {
    local x <close> = func2close(coroutine.yield)   -- "regular" yield
    local extra <close> = func2close(fun (self) {
      assert(self == extrares)
      coroutine.yield(100)    -- first (extra) yield
    })
    extrares = extra
    return array.unpack([10, x, 30])
  }
  check(foo, true, 10, "x", 30)
  assert(extrares == 100)

  local fun foo () {
    local x <close> = func2close(coroutine.yield)   -- "regular" yield
    return
  }
  check(foo, false)

  local fun foo () {
    local x <close> = func2close(coroutine.yield)   -- "regular" yield
    local y, z = 20, 30
    return x
  }
  check(foo, false, "x")

  local fun foo () {
    local x <close> = func2close(coroutine.yield)   -- "regular" yield
    local extra <close> = func2close(coroutine.yield)  -- extra yield
    return array.unpack([], 0, 99)   -- 100 nils
  }
  check(foo, true, array.unpack([], 0, 99))

}

do {
  -- yielding inside closing metamethods after an error

  local co = coroutine.wrap(fun () {

    local fun foo (err) {

      local z <close> = func2close(fun(_, msg) {
        assert(msg == null or msg == err + 20)
        coroutine.yield("z")
        return 100, 200
      })

      local y <close> = func2close(fun(_, msg) {
        -- still gets the original error (if any)
        assert(msg == err or (msg == null and err == 1))
        coroutine.yield("y")
        if ( err ) { error(err + 20) }   -- creates or changes the error
      })

      local x <close> = func2close(fun(_, msg) {
        assert(msg == err or (msg == null and err == 1))
        coroutine.yield("x")
        return 100, 200
      })

      if ( err == 10 ) { error(err) } else { return 10, 20 }
    }

    coroutine.yield(pcall(foo, null))  -- no error
    coroutine.yield(pcall(foo, 1))    -- error in __close
    return pcall(foo, 10)     -- 'foo' will raise an error
  })

  local a, b = co()   -- first foo: no error
  assert(a == "x" and b == null)    -- yields inside 'x'; Ok
  a, b = co()
  assert(a == "y" and b == null)    -- yields inside 'y'; Ok
  a, b = co()
  assert(a == "z" and b == null)    -- yields inside 'z'; Ok
  local a, b, c = co()
  assert(a and b == 10 and c == 20)   -- returns from 'pcall(foo, nil)'

  local a, b = co()   -- second foo: error in __close
  assert(a == "x" and b == null)    -- yields inside 'x'; Ok
  a, b = co()
  assert(a == "y" and b == null)    -- yields inside 'y'; Ok
  a, b = co()
  assert(a == "z" and b == null)    -- yields inside 'z'; Ok
  local st, msg = co()             -- reports the error in 'y'
  assert(not st and msg == 21)

  local a, b = co()    -- third foo: error in function body
  assert(a == "x" and b == null)    -- yields inside 'x'; Ok
  a, b = co()
  assert(a == "y" and b == null)    -- yields inside 'y'; Ok
  a, b = co()
  assert(a == "z" and b == null)    -- yields inside 'z'; Ok
  local st, msg = co()    -- gets final error
  assert(not st and msg == 10 + 20)

}


do {
  -- an error in a wrapped coroutine closes variables
  local x = false
  local y = false
  local co = coroutine.wrap(fun () {
    local xv <close> = func2close(fun () { x = true })
    do {
      local yv <close> = func2close(fun () { y = true })
      coroutine.yield(100)   -- yield doesn't close variable
    }
    coroutine.yield(200)   -- yield doesn't close variable
    error(23)              -- error does
  })

  local b = co()
  assert(b == 100 and not x and not y)
  b = co()
  assert(b == 200 and not x and y)
  local a, b = pcall(co)
  assert(not a and b == 23 and x and y)
}


do {

  -- error in a wrapped coroutine raising errors when closing a variable
  local x = 0
  local co = coroutine.wrap(fun () {
    local xx <close> = func2close(fun (_, msg) {
      x = x + 1;
      assert(string.find(msg, "@XXX"))
      error("@YYY")
    })
    local xv <close> = func2close(fun () { x = x + 1; error("@XXX") })
    coroutine.yield(100)
    error(200)
  })
  assert(co() == 100); assert(x == 0)
  local st, msg = pcall(co); assert(x == 2)
  assert(not st and string.find(msg, "@YYY"))   -- should get error raised

  local x = 0
  local y = 0
  co = coroutine.wrap(fun () {
    local xx <close> = func2close(fun (_, err) {
      y = y + 1;
      assert(string.find(err, "XXX"))
      error("YYY")
    })
    local xv <close> = func2close(fun () {
      x = x + 1; error("XXX")
    })
    coroutine.yield(100)
    return 200
  })
  assert(co() == 100); assert(x == 0)
  local st, msg = pcall(co)
  assert(x == 1 and y == 1)
  -- should get first error raised
  assert(not st and string.find(msg, "%w+%.%w+:%d+: YYY"))

}


-- a suspended coroutine should not close its variables when collected
local co
co = coroutine.wrap(fun() {
  -- should not run
  local x <close> = func2close(fun () { os.exit(false) })
  co = null
  coroutine.yield()
})
co()                 -- start coroutine
assert(co == null)    -- eventually it will be collected
collectgarbage()


if ( rawget(_G, "T") ) {
  print("to-be-closed variables x coroutines in C")
  do {
    local token = 0
    local count = 0
    local f = T.makeCfunc"""
      toclose 1
      toclose 2
      return .
    """

    local obj = func2close(fun (_, msg) {
      count = count + 1
      token = coroutine.yield(count, token)
    })

    local co = coroutine.wrap(f)
    local ct, res = co(obj, obj, 10, 20, 30, 3)   -- will return 10, 20, 30
    -- initial token value, after closing 2nd obj
    assert(ct == 1 and res == 0)
    -- run until yield when closing 1st obj
    ct, res = co(100)
    assert(ct == 2 and res == 100)
    res = {co(200)}      -- run until end
    assert(res[1] == 10 and res[2] == 20 and res[3] == 30 and res[4] == null)
    assert(token == 200)
  }

  do {
    local f = T.makeCfunc"""
      toclose 1
      return .
    """

    local obj = func2close(fun () {
      local temp
      local x <close> = func2close(fun () {
        coroutine.yield(temp)
        return 1,2,3    -- to be ignored
      })
      temp = coroutine.yield("closing obj")
      return 1,2,3    -- to be ignored
    })

    local co = coroutine.wrap(f)
    local res = co(obj, 10, 30, 1)   -- will return only 30
    assert(res == "closing obj")
    res = co("closing x")
    assert(res == "closing x")
    res = {co()}
    assert(res[1] == 30 and res[2] == null)
  }

  do {
    -- still cannot yield inside 'closeslot'
    local f = T.makeCfunc"""
      toclose 1
      closeslot 1
    """
    local obj = func2close(coroutine.yield)
    local co = coroutine.create(f)
    local st, msg = coroutine.resume(co, obj)
    assert(not st and string.find(msg, "attempt to yield across"))

    -- nor outside a coroutine
    local f = T.makeCfunc"""
      toclose 1
    """
    local st, msg = pcall(f, obj)
    assert(not st and string.find(msg, "attempt to yield from outside"))
  }
}


do {
  -- detail in scopes of variables in the loop of 'repeat-until'
  local res = {}
  local fun foo (a) {
    repeat {
      local x
      local i <close> = setmetatable({}, {__close = fun () {
              res[#res + 1] = debug.getlocal(2, 2)   -- get 'x'
              res[#res + 1] = debug.getlocal(2, 3)   -- get 'i'
              a = true
            }})
    if ( a
  ) { break } }}
  foo(false)
  -- loop variables still in scope when closing 'i', both when 'repeat'
  -- repeats and when 'repeat' stops.
  assert(res[1] == "x" and res[2] == "i" and res[3] == "x" and res[4] == "i")
}


-- to-be-closed variables in generic for loops
do {
  local numopen = 0
  local fun open (x) {
    numopen = numopen + 1
    return
      fun () {   -- iteration function
        x = x - 1
        if ( x > 0 ) { return x }
      },
      null,   -- state
      null,   -- control variable
      func2close(fun () { numopen = numopen - 1 })   -- closing function
  }

  local s = 0
  for ( i in open(10) ) {
     s = s + i
  }
  assert(s == 45 and numopen == 0)

  local s = 0
  for ( i in open(10) ) {
     if ( i < 5 ) { break }
     s = s + i
  }
  assert(s == 35 and numopen == 0)

  local s = 0
  for ( i in open(10) ) {
    for ( j in open(10) ) {
       if ( i + j < 5 ) { goto endloop }
       s = s + i
    }
  }
  ::endloop::
  assert(s == 375 and numopen == 0)
}

print('OK')

return 5,f

}   -- }

