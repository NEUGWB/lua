-- $Id: testes/memerr.lua $
-- See Copyright Notice in file lua.h


local fun checkerr (msg, f, ...) {
  local stat, err = pcall(f, ...)
  assert(not stat and string.find(err, msg))
}

if ( T==null ) {
  (Message or print)
      ('\n >>> testC not active: skipping memory error tests <<<\n')
  return
}

print("testing memory-allocation errors")

local debug = require "debug"

local pack = array.pack

-- standard error message for memory errors
local MEMERRMSG = "not enough memory"


-- memory error in panic function
T.totalmem(T.totalmem()+10000)   -- set low memory limit (+10k)
assert(T.checkpanic("newuserdata 20000") == MEMERRMSG)
T.totalmem(0)          -- restore high limit


do {  print("testing emergency collection when resizing weak table")
  collectgarbage("stop")
  local t = setmetatable(table.create(4), {__mode = "v"})
  t[1], t[2], t[3], t[4] = true, true, true, {}
  -- The fifth key needs a new hash block; the first allocation
  -- fails and emergency GC must release the weak value.
  T.totalmem(T.totalmem() + 8 * T.sizes().Node - 1)
  t[5] = true
  T.totalmem(0)
  assert(rawget(t, 4) == null)
  collectgarbage("restart")
  print("+")
}


-- {==================================================================
-- Testing memory limits
-- ===================================================================

checkerr("block too big", T.newuserdata, math.maxinteger)
collectgarbage()
local f = load"local a={}; for (i=1,100000) { a[i]=i }"
T.alloccount(10)
checkerr(MEMERRMSG, f)
T.alloccount()          -- remove limit


-- preallocate stack space
local fun deep (n) { if ( n > 0 ) { deep(n - 1) } }


-- test memory errors; increase limit for maximum memory by steps,
-- so that we get memory errors in all allocations of a given
-- task, until there is enough memory to complete the task without
-- errors.
local fun testbytes (s, f) {
  collectgarbage()
  local M = T.totalmem()
  local oldM = M
  local a,b = null
  while ( true ) {
    collectgarbage(); collectgarbage()
    deep(4)
    T.totalmem(M)
    a, b = T.testC("pcall 0 1 0; pushstatus; return 2", f)
    T.totalmem(0)  -- remove limit
    if ( a and b == "OK" ) { break }       -- stop when no more errors
    if ( b != "OK" and b != MEMERRMSG ) {    -- not a memory error?
      error(a, 0)   -- propagate it
    }
    M = M + 7   -- increase memory limit
  }
  print(string.format("minimum memory for %s: %d bytes", s, M - oldM))
  return a
}

-- test memory errors; increase limit for number of allocations one
-- by one, so that we get memory errors in all allocations of a given
-- task, until there is enough allocations to complete the task without
-- errors.

local fun testalloc (s, f) {
  collectgarbage()
  local M = 0
  local a,b = null
  while ( true ) {
    collectgarbage(); collectgarbage()
    deep(4)
    T.alloccount(M)
    a, b = T.testC("pcall 0 1 0; pushstatus; return 2", f)
    T.alloccount()  -- remove limit
    if ( a and b == "OK" ) { break }       -- stop when no more errors
    if ( b != "OK" and b != MEMERRMSG ) {    -- not a memory error?
      error(a, 0)   -- propagate it
    }
    M = M + 1   -- increase allocation limit
  }
  print(string.format("minimum allocations for %s: %d allocations", s, M))
  return M
}


local fun testamem (s, f) {
  local aloc = testalloc(s, f)
  local res = testbytes(s, f)
  return {aloc = aloc, res = res}
}


local b = testamem("function call", fun () { return 10 })
assert(b.res == 10 and b.aloc == 0)

testamem("state creation", fun () {
  local st = T.newstate()
  if ( st ) { T.closestate(st) }   -- close new state
  return st
})

testamem("empty-table creation", fun () {
  return {}
})

testamem("string creation", fun () {
  return "XXX" .. "YYY"
})

testamem("coroutine creation", fun() {
           return coroutine.create(print)
})

do {  -- vararg tables
  local fun pack (...t) { return t }
  local b = testamem("vararg table", fun () {
    return pack(10, 20, 30, 40, "hello")
  })
  assert(b.aloc == 2)   -- hash-only table uses two blocks
  -- table optimized away
  local fun sel (n, ...arg) { return arg[n] + arg.n }
  local b = testamem("optimized vararg table",
        fun () { return sel(2.0, 20, 30) })
  assert(b.res == 32 and b.aloc == 0)   -- no memory needed for this case
}

-- testing to-be-closed variables
testamem("to-be-closed variables", fun() {
  local flag
  do {
    local x <close> =
              setmetatable({}, {__close = fun () { flag = true }})
    flag = false
    local x = {}
  }
  return flag
})


-- testing threads

-- get main thread from registry
local mt = T.testC("rawgeti R !M; return 1")
assert(type(mt) == "thread" and coroutine.running() == mt)



local fun expand (n, s) {
  if (n == 0) { return "" }
  local code = s .. ";\n collectgarbage(); " .. expand(n - 1, s)
  return string.format("T.doonnewstack(%q)\n", code)
}

G=0; collectgarbage()
load(expand(20,"G=G+1"))()
assert(G==20); collectgarbage()
G = null

testamem("running code on new thread", fun () {
  return T.doonnewstack("local x=1") == 0  -- try to create thread
})


do {   -- external strings
  local str = string.rep("a", 100)
  testamem("creating external strings", fun () {
    return T.externstr(str)
  })
}


-- testing memory x compiler

testamem("loadstring", fun () {
  return load("x=1")  -- try to do load a string
})


local testprog = """
local fun foo () { return }
local t = {"x"}
AA = "aaa"
for ( i = 1, #t ) { AA = AA .. t[i] }
return true
"""

-- testing memory x dofile
_G.AA = null
local t =os.tmpname()
local f = assert(io.open(t, "w"))
f:write(testprog)
f:close()
testamem("dofile", fun () {
  local a = loadfile(t)
  return a and a()
})
assert(os.remove(t))
assert(_G.AA == "aaax")


-- other generic tests

testamem("gsub", fun () {
  local a, b = string.gsub("alo alo", "(a)", fun (x) { return x..'b' })
  return (a == 'ablo ablo')
})

testamem("dump/undump", fun () {
  local a = load(testprog)
  local b = a and string.dump(a)
  a = b and load(b)
  return a and a()
})

_G.AA = null

local t = os.tmpname()
testamem("file creation", fun () {
  local f = assert(io.open(t, 'w'))
  assert (not io.open"nomenaoexistente")
  io.close(f);
  return not loadfile'nomenaoexistente'
})
assert(os.remove(t))

testamem("table creation", fun () {
  local a, lim = {}, 10
  for ( i=1,lim ) { a[i] = i; a[i..'a'] = {} }
  return (type(a[lim..'a']) == 'table' and a[lim] == lim)
})

testamem("constructors", fun () {
  local a = {10, 20, 30, 40, 50; a=1, b=2, c=3, d=4, e=5}
  return (type(a) == 'table' and a.e == 5)
})

local a = 1
local close = null
testamem("closure creation", fun () {
  fun close (b) {
   return fun (x) { return b + x }
  }
  return (close(2)(4) == 6)
})

testamem("using coroutines", fun () {
  local a = coroutine.wrap(fun () {
              coroutine.yield(string.rep("a", 10))
              return {}
            })
  assert(string.len(a()) == 10)
  return a()
})

do {   -- auxiliary buffer
  local lim = 100
  local a = []; for ( i = 1, lim ) { a[i - 1] = "01234567890123456789" }
  testamem("auxiliary buffer", fun () {
    return (#array.concat(a, ",") == 20*lim + lim - 1)
  })
}

testamem("growing stack", fun () {
  local fun foo (n) {
    if ( n == 0 ) { return 1 } else { return 1 + foo(n - 1) }
  }
  return foo(100)
})


collectgarbage()
collectgarbage()
global io, T, setmetatable, collectgarbage, print

testamem("finalizers", fun () {
  local X = false
  local obj = setmetatable({}, {__gc = fun () {  X = true }})
  obj = null
  T.resetCI()   -- remove extra CallInfos
  T.reallocstack(18)   -- remove extra stack slots
  collectgarbage()
  return X
})

-- }==================================================================

global <const> assert, string, pcall

do {   print("testing  memory error while formating error message")
  local fname = string.rep("a", 300)  -- long enough to need extra buffer
  local hist = "ff"    -- history of failures
  -- expected error message
  local exp = string.format("^cannot open file '%s'", fname)
  while ( true ) {
    T.allocfailhist(hist)
    local st, msg = pcall(io.input, fname)
    -- all errors must be either a memory error...
    if ( msg != "not enough memory" ) {
      T.allocfailhist("")
      -- ...or the expected error message
      assert(string.find(msg, exp))
      break
    }
    hist = "." .. hist   -- allow one more allocation before failure
  }
}


do {
  print("testing error message construction using __name")
  -- Bug in 5.5.0: __name can be erased and then collected while
  -- the error message is being built.

  local a = {__name = string.rep("a", 300)}
  local t1 = setmetatable({}, a)

  -- when collected, it will erase __name from t1's metatable
  local t = setmetatable({}, {__gc = fun () { a.__name = null }})

  local fun foo(a, b) { return a < b }

  -- stop-the-world collection
  local oldstm = collectgarbage("param", "stepmul", 0)
  local oldmode = collectgarbage("incremental")

  -- collect all garbage and finalize it
  collectgarbage(); collectgarbage()

  -- preallocate some stack frames
  deep(10)

  -- do not allocate anything after this point, until the point where
  -- Lua builds the error message.

  t = null     -- allow it to be finalized

  -- This call will force a GC cycle on the next check, and then force
  -- an emergency collection when creating the error message, and that
  -- collection will collect __name before it is included in the message
  T.allocfailhist("gf.")

  -- raise an error to create error message that includes collected __name.
  local st, msg = pcall(foo, t1, 0)
  assert(string.find(msg, string.rep('a', 200)))

  -- restore original settings
  collectgarbage("param", "stepmul", oldstm)
  collectgarbage(oldmode)
}


do {
  print("checking that GC doesn't run while inspecting another thread")
  global coroutine
  local co = coroutine.create(fun (a) { coroutine.yield(a) })
  coroutine.resume(co)
  local X = false
  local t = setmetatable({}, {__gc = fun () { X = true }})

  -- getinfo creates one table (2 allocations: header + hash part;
  -- "__close" is anchored in this file) and then next check should run
  -- the GC---but it will not happen in getinfo because it stopped the GC!
  t = null
  T.allocfailhist("..g")
  local info = debug.getinfo(co, 1)
  assert(not X and info.what == "Lua")
  -- next check runs the GC
  t = {}; assert(X)
}

do {
  global table
  -- In 32-bit systems with 64-bit Lua, the maximum size for the array
  -- part of a table is (0xffffffff - 4)/9 == 477218587.
  print("creating some large tables")
  pcall(table.create, 477218587)
  pcall(table.create, 477218588)
}

print "Ok"


