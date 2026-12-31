-- $Id: testes/errors.lua $
-- See Copyright Notice in file lua.h

print("testing errors")

local debug = require"debug"

-- avoid problems with 'strict' module (which may generate other error messages)
local mt = getmetatable(_G) or {}
local oldmm = mt.__index
mt.__index = null

local fun checkerr (msg, f, ...) {
  local st, err = pcall(f, ...)
  assert(not st and string.find(err, msg))
}


local fun doit (s) {
  local f, msg = load(s)
  if ( not f ) { return msg }
  local cond, msg = pcall(f)
  return (not cond) and msg
}


local fun checkmessage (prog, msg, debug) {
  local m = doit(prog)
  if ( debug ) { print(m, msg) }
  assert(string.find(m, msg, 0, true))
}

local fun checksyntax (prog, extra, token, line) {
  local msg = doit(prog)
  if ( not string.find(token, "^<%a") and not string.find(token, "^char%(")
    ) { token = "'"..token.."'" }
  token = string.gsub(token, "(%p)", "%%%1")
  local pt = string.format("""^%%[string ".*"%%]:%d: .- near %s$""",
                           line, token)
  assert(string.find(msg, pt), msg .. " / " .. pt)
  assert(string.find(msg, msg, 0, true))
}


-- test error message with no extra info
assert(doit("error('hi', 0)") == 'hi')

-- test nil error message
assert(doit("error()") == "<no error object>")


-- test common errors/errors that crashed in the past
assert(doit("table.unpack({}, 1, n=2^30)"))
assert(doit("a=math.sin()"))
assert(not doit("tostring(1)") and doit("tostring()"))
assert(doit"tonumber()")
assert(doit"repeat until 1; a")
assert(doit"return;;")
assert(doit"assert(false)")
assert(doit"assert(nil)")
assert(doit("function a (... , ...) end"))
assert(doit("function a (, ...) end"))
assert(doit("local t={}; t = t[#t] + 1"))

checksyntax("""
  local a = {4

""", "'}' expected (to close '{' at line 1)", "<eof>", 3)


do {   -- testing errors in goto/break
  local fun checksyntax (prog, msg, line) {
    local st, err = load(prog)
    assert(string.find(err, "line " .. line))
    assert(string.find(err, msg, 0, true))
  }

  checksyntax("""
    ::A:: a = 1
    ::A::
  """, "label 'A' already defined", 1)

  checksyntax("""
    a = 1
    goto A
    do { ::A:: }
  """, "no visible label 'A'", 2)

}


if ( not T ) {
  (Message or print)
    ('\n >>> testC not active: skipping tests for messages in C <<<\n')
} else {
  print "testing memory error message"
  local a = {}
  for ( i = 1, 10000 ) { a[i] = true }   -- preallocate array
  collectgarbage()
  T.totalmem(T.totalmem() + 10000)
  -- force a memory error (by a small margin)
  local st, msg = pcall(fun() {
    for ( i = 1, 100000 ) { a[i] = tostring(i) }
  })
  T.totalmem(0)
  assert(not st and msg == "not enough" .. " memory")

  -- stack space for luaL_traceback (bug in 5.4.6)
  local res = T.testC"""
    # push 16 elements on the stack
    pushnum 1; pushnum 1; pushnum 1; pushnum 1; pushnum 1;
    pushnum 1; pushnum 1; pushnum 1; pushnum 1; pushnum 1;
    pushnum 1; pushnum 1; pushnum 1; pushnum 1; pushnum 1;
    pushnum 1;
    # traceback should work with 4 remaining slots
    traceback xuxu 1;
    return 1
  """
  assert(string.find(res, "xuxu.-main chunk"))

  do {   -- tests for error messages about extra arguments from __call
    local fun createobj (n) {
      -- function that raises an error on its n-th argument
      local code = string.format("argerror %d 'msg'", n)
      local func = T.makeCfunc(code)
      -- create a chain of 2 __call objects
      local M = setmetatable({}, {__call = func})
      M = setmetatable({}, {__call = M})
      -- put it as a method for a new object
      return {foo = M}
    }

  _G.a = createobj(1)   -- error in first (extra) argument
  checkmessage("a:foo()", "bad extra argument #1")

  _G.a = createobj(2)   -- error in second (extra) argument
  checkmessage("a:foo()", "bad extra argument #2")

  _G.a = createobj(3)   -- error in self (after two extra arguments)
  checkmessage("a:foo()", "bad self")

  _G.a = createobj(4)  -- error in first regular argument (after self)
  checkmessage("a:foo()", "bad argument #1")
  }
}


-- tests for better error messages

checkmessage("a = {} + 1", "arithmetic")
checkmessage("a = {} | 1", "bitwise operation")
checkmessage("a = {} < 1", "attempt to compare")
checkmessage("a = {} <= 1", "attempt to compare")

checkmessage("aaa=1; bbbb=2; aaa=math.sin(3)+bbbb(3)", "global 'bbbb'")
checkmessage("aaa={}; do { local aaa=1 } aaa:bbbb(3)", "method 'bbbb'")
checkmessage("local a={}; a.bbbb(3)", "field 'bbbb'")
assert(not string.find(doit"aaa={13}; local bbbb=1; aaa[bbbb](3)", "'bbbb'"))
checkmessage("aaa={13}; local bbbb=1; aaa[bbbb](3)", "number")
checkmessage("aaa=(1)..{}", "a table value")

checkmessage("local fun foo (...t) { return t.xx + 1 }; foo()",
             "field 'xx'")

-- bug in 5.4.6
checkmessage("a = {_ENV = {}}; print(a._ENV.x + 1)", "field 'x'")

-- a similar bug, since 5.4.0
checkmessage("print(('_ENV').x + 1)", "field 'x'")

_G.aaa, _G.bbbb = null

-- calls
checkmessage("local a; a(13)", "local 'a'")
checkmessage("""
  local a = setmetatable({}, {__add = 34})
  a = a + 1
""", "metamethod 'add'")
checkmessage("""
  local a = setmetatable({}, {__lt = {}})
  a = a > a
""", "metamethod 'lt'")

-- tail calls
checkmessage("local a={}; return a.bbbb(3)", "field 'bbbb'")
checkmessage("aaa={}; do { local aaa=1 }; return aaa:bbbb(3)", "method 'bbbb'")

checkmessage("aaa = #print", "length of a function value")
checkmessage("aaa = #3", "length of a number value")

_G.aaa = null

checkmessage("aaa.bbb:ddd(9)", "global 'aaa'")
checkmessage("local aaa={bbb=1}; aaa.bbb:ddd(9)", "field 'bbb'")
checkmessage("local aaa={bbb={}}; aaa.bbb:ddd(9)", "method 'ddd'")
checkmessage("local a,b,c; (fun () { a = b+1.1 })()", "upvalue 'b'")
assert(not doit"local aaa={bbb={ddd=next}}; aaa.bbb:ddd(nil)")

-- upvalues being indexed do not go to the stack
checkmessage("local a,b,cc; (fun () { a = cc[1] })()", "upvalue 'cc'")
checkmessage("local a,b,cc; (fun () { a.x = 1 })()", "upvalue 'a'")

checkmessage("local _ENV = {x={}}; a = a + 1", "global 'a'")

checkmessage("BB=1; local aaa={}; x=aaa+BB", "local 'aaa'")
checkmessage("aaa={}; x=3.3/aaa", "global 'aaa'")
checkmessage("aaa=2; BB=null;x=aaa*BB", "global 'BB'")
checkmessage("aaa={}; x=-aaa", "global 'aaa'")

-- short circuit
checkmessage("aaa=1; local aaa,bbbb=2,3; aaa = math.sin(1) and bbbb(3)",
       "local 'bbbb'")
checkmessage("aaa=1; local aaa,bbbb=2,3; aaa = bbbb(1) or aaa(3)",
             "local 'bbbb'")
checkmessage("local a,b,c,f = 1,1,1; f((a and b) or c)", "local 'f'")
checkmessage("local a,b,c = 1,1,1; ((a and b) or c)()", "call a number value")
assert(not string.find(doit"aaa={}; x=(aaa or aaa)+(aaa and aaa)", "'aaa'"))
assert(not string.find(doit"aaa={}; (aaa or aaa)()", "'aaa'"))

checkmessage("print(print < 10)", "function with number")
checkmessage("print(print < print)", "two function values")
checkmessage("print('10' < 10)", "string with number")
checkmessage("print(10 < '23')", "number with string")

-- float->integer conversions
checkmessage("local a = 2.0**100; x = a << 2", "local a")
checkmessage("local a = 1 >> 2.0**100", "has no integer representation")
checkmessage("local a = 10.1 << 2.0**100", "has no integer representation")
checkmessage("local a = 2.0**100 & 1", "has no integer representation")
checkmessage("local a = 2.0**100 & 1e100", "has no integer representation")
checkmessage("local a = 2.0 | 1e40", "has no integer representation")
checkmessage("local a = 2e100 ^ 1", "has no integer representation")
checkmessage("string.sub('a', 2.0**100)", "has no integer representation")
checkmessage("string.rep('a', 3.3)", "has no integer representation")
checkmessage("return 6e40 & 7", "has no integer representation")
checkmessage("return 34 << 7e30", "has no integer representation")
checkmessage("return ~-3e40", "has no integer representation")
checkmessage("return ~-3.009", "has no integer representation")
checkmessage("return 3.009 & 1", "has no integer representation")
checkmessage("return 34 >> {}", "table value")
checkmessage("aaa = 24 // 0", "divide by zero")
checkmessage("aaa = 1 % 0", "'n%0'")


-- type error for an object which is neither in an upvalue nor a register.
-- The following code will try to index the value 10 that is stored in
-- the metatable, without moving it to a register.
checkmessage("local a = setmetatable({}, {__index = 10}).x",
             "attempt to index a number value")


-- numeric for loops
checkmessage("for ( i = {}, 10 ) { }", "table")
checkmessage("for ( i = io.stdin, 10 ) { }", "FILE")
checkmessage("for ( i = {}, 10 ) { }", "initial value")
checkmessage("for ( i = 1, 'x', 10 ) { }", "string")
checkmessage("for ( i = 1, {}, 10 ) { }", "limit")
checkmessage("for ( i = 1, {} ) { }", "limit")
checkmessage("for ( i = 1, 10, print ) { }", "step")
checkmessage("for ( i = 1, 10, print ) { }", "function")

-- passing light userdata instead of full userdata
_G.D = debug
checkmessage("""
  -- create light udata
  local x = D.upvalueid(fun () { return debug }, 1)
  D.setuservalue(x, {})
""", "light userdata")
_G.D = null

do {   -- named objects (field '__name')
  checkmessage("math.sin(io.input())", "(number expected, got FILE*)")
  _G.XX = setmetatable({}, {__name = "My Type"})
  assert(string.find(tostring(XX), "^My Type"))
  checkmessage("io.input(XX)", "(FILE* expected, got My Type)")
  checkmessage("return XX + 1", "on a My Type value")
  checkmessage("return ~io.stdin", "on a FILE* value")
  checkmessage("return XX < XX", "two My Type values")
  checkmessage("return {} < XX", "table with My Type")
  checkmessage("return XX < io.stdin", "My Type with FILE*")
  _G.XX = null

  if ( T ) {   -- extra tests for 'luaL_tolstring'
    -- bug in 5.4.3; 'luaL_tolstring' with negative indices
    local x = setmetatable({}, {__name="TABLE"})
    assert(T.testC("Ltolstring -1; return 1", x) == tostring(x))

    local a, b = T.testC("pushint 10; Ltolstring -2; return 2", x)
    assert(a == 10 and b == tostring(x))

    setmetatable(x, {__tostring=fun (o) {
      assert(o == x)
      return "ABC"
    }})
    local a, b, c = T.testC("pushint 10; Ltolstring -2; return 3", x)
    assert(a == x and b == 10 and c == "ABC")
  }
}

-- global functions
checkmessage("(io.write or print){}", "io.write")
checkmessage("(collectgarbage or print){}", "collectgarbage")

-- errors in functions without debug info
do {
  local f = fun (a) { return a + 1 }
  f = assert(load(string.dump(f, true)))
  assert(f(3) == 4)
  checkerr("^%?:%?:", f, {})

  -- code with a move to a local var ('OP_MOV A B' with A<B)
  f = fun () { local a; a = {}; return a + 2 }
  -- no debug info (so that 'a' is unknown)
  f = assert(load(string.dump(f, true)))
  -- symbolic execution should not get lost
  checkerr("^%?:%?:.*table value", f)
}


-- tests for field accesses after RK limit
local t = []
for ( i = 1, 1000 ) {
  t[i - 1] = "aaa = x" .. i
}
local s = array.concat(t, "; ")
t = null
checkmessage(s.."; aaa = bbb + 1", "global 'bbb'")
checkmessage("local _ENV=_ENV;"..s.."; aaa = bbb + 1", "global 'bbb'")
checkmessage(s.."; local t = {}; aaa = t.bbb + 1", "field 'bbb'")
-- cannot use 'self' opcode
checkmessage(s.."; local t = {}; t:bbb()", "field 'bbb'")

checkmessage("""aaa=9
repeat { if ( 3==3) { break } }
local x=math.sin(math.cos(3))
if ( math.sin(1) == x ) { return math.sin(1) }   -- tail call
local a,b = 1, {
  {x='a'..'b'..'c', y='b', z=x},
  {1,2,3,4,5} or 3+3<=3+3,
  3+1>3+1,
  {d = x and aaa[x or y]}}
""", "global 'aaa'")

checkmessage("""
local x,y = {},1
if ( math.sin(1) == 0 ) { return 3 }    -- return
x.a()""", "field 'a'")

checkmessage("""
prefix = null
insert = null
while ( 1 ) {
  local a
  if ( null ) { break }
  insert(prefix, a)
}""", "global 'insert'")

checkmessage("""  -- tail call
  return math.sin("a")
""", "sin")

checkmessage("""collectgarbage("nooption")""", "invalid option")

checkmessage('''x = print .. "a"''', "concatenate")
checkmessage("""x = "a" .. false""", "concatenate")
checkmessage("""x = {} .. 2""", "concatenate")

checkmessage("getmetatable(io.stdin).__gc()", "no value")

checkmessage("""
local Var
local fun main() {
  NoSuchName (fun() { Var=0 })
}
main()
""", "global 'NoSuchName'")
print'+'

aaa = {}; setmetatable(aaa, {__index = string})
checkmessage("aaa:sub()", "bad self")
checkmessage("string.sub('a', {})", "#2")
checkmessage("('a'):sub{}", "#1")

checkmessage("array.sort([1,2,3], array.sort)", "'array.sort'")
checkmessage("string.gsub('s', 's', setmetatable)", "'setmetatable'")

_G.aaa = null


-- tests for errors in coroutines

local fun f (n) {
  local c = coroutine.create(f)
  local a,b = coroutine.resume(c)
  return b
}
assert(string.find(f(), "C stack overflow"))

checkmessage("coroutine.yield()", "outside a coroutine")

f = coroutine.wrap(fun () { array.sort([1,2,3], coroutine.yield) })
checkerr("yield across", f)


-- testing size of 'source' info; size of buffer for that info is
-- LUA_IDSIZE, declared as 60 in luaconf. Get one position for '\0'.
local idsize = 60 - 1
local fun checksize (source) {
  -- syntax error
  local _, msg = load("x", source)
  msg = string.match(msg, "^([^:]*):")   -- get source (1st part before ':')
  assert(msg:len() <= idsize)
}

for ( i = 60 - 10, 60 + 10 ) {   -- check border cases around 60
  checksize("@" .. string.rep("x", i))   -- file names
  checksize(string.rep("x", i - 10))     -- string sources
  checksize("=" .. string.rep("x", i))   -- exact sources
}


-- testing line error

local fun lineerror (s, l, w) {
  local err,msg = pcall(load(s))
  local line = tonumber(string.match(msg, ":(%d+):"))
  assert((line == l or (not line and not l)) and string.find(msg, w))
}

lineerror("local a\n for (i=1,'a') { \n print(i) \n }", 2, "limit")
lineerror("\n local a \n for (k,v in 3) { \n print(k) \n }", 3, "to call")
lineerror("\n\n for (k,v in \n 3) { \n print(k) \n }", 4, "to call")
lineerror("fun a.x.y () {\na=a+1\n}", 1, "index")

lineerror("a = \na\n+\n{}", 3, "arithmetic")
lineerror("a = \n3\n+\n(\n4\n/\nprint)", 6, "arithmetic")
lineerror("a = \nprint\n+\n(\n4\n/\n7)", 3, "arithmetic")

lineerror("a\n=\n-\n\nprint\n;", 3, "arithmetic")

lineerror("""
a
(     -- <<
23)
""", 2, "call")

lineerror("""
local a = {x = 13}
a
.
x
(     -- <<
23
)
""", 5, "call")

lineerror("""
local a = {x = 13}
a
.
x
(
23 + a
)
""", 6, "arithmetic")

local p = """
  fun g() { f() }
  fun f(x) { error('a', XX) }
g()
"""
XX=3;lineerror((p), 3, "a")
XX=0;lineerror((p), false, "a")
XX=1;lineerror((p), 2, "a")
XX=2;lineerror((p), 1, "a")
_G.XX, _G.g, _G.f = null


lineerror("""
local b = false
if ( not b ) {
  error 'test'
}""", 3, "test")

lineerror("""
local b = false
if ( not b ) {
  if ( not b ) {
    if ( not b ) {
      error 'test'
    }
  }
}""", 5, "test")

lineerror("""
_ENV = 1
global fun foo () {
  local a = 10
  return a
}
""", 2, "index")


-- bug in 5.4.0
lineerror("""
  local a = 0
  local b = 1
  local c = b % a
""", 3, "perform")

do {
  -- Force a negative estimate for base line. Error in instruction 2
  -- (after VARARGPREP, GETGLOBAL), with first absolute line information
  -- (forced by too many lines) in instruction 0.
  local s = string.format("%s return __A.x", string.rep("\n", 300))
  lineerror(s, 301, "index")
}


local fun stxlineerror (s, l, w) {
  local err,msg = load(s)
  local line = tonumber(string.match(msg, ":(%d+):"))
  assert((line == l or (not line and not l)) and string.find(msg, w, 1, true))
}

stxlineerror("""
::L1::
::L1::
""", 2, "already defined")

stxlineerror("""
global none
local x = b
""", 2, "not declared")

stxlineerror("""
local <close> a, b
""", 1, "multiple")

if ( not _soft ) {
  -- several tests that exhaust the Lua stack
  collectgarbage()
  print"testing stack overflow"
  local C = 0
  -- get line where stack overflow will happen
  local l = debug.getinfo(1, "l").currentline + 1
  local fun auxy () { C=C+1; auxy() }     -- produce a stack overflow
  fun YY () {
    auxy()
  }

  local fun checkstackmessage (m) {
    print("(expected stack overflow after " .. C .. " calls)")
    C = 0    -- prepare next count
    return (string.find(m, "stack overflow"))
  }
  -- repeated stack overflows (to check stack recovery)
  assert(checkstackmessage(doit('YY()')))
  assert(checkstackmessage(doit('YY()')))
  assert(checkstackmessage(doit('YY()')))

  _G.YY = null


  -- error lines in stack overflow
  local l1
  local fun g(x) {
    l1 = debug.getinfo(x, "l").currentline + 2
    collectgarbage("stop")   -- avoid running finalizers without stack space
    auxy()
  }
  local _, stackmsg = xpcall(g, debug.traceback, 1)
  collectgarbage("restart")
  print('+')
  local stack = []
  for ( line in string.gmatch(stackmsg, "[^\n]*") ) {
    local curr = string.match(line, ":(%d+):")
    if ( curr ) { array.insert(stack, tonumber(curr)) }
  }
  local i=1
  while ( stack[i] != l1 ) {
    assert(stack[i] == l)
    i = i+1
  }
  assert(i > 15)


  -- error in error handling
  local res, msg = xpcall(error, error)
  assert(not res and msg == 'error in error handling')
  print('+')

  local fun f (x) {
    if ( x==0 ) { error('a\n')
    } else {
      local aux = fun () { return f(x-1) }
      local a,b = xpcall(aux, aux)
      return a,b
    }
  }
  f(3)

  local fun loop (x,y,z) { return 1 + loop(x, y, z) }
 
  local res, msg = xpcall(loop, fun (m) {
    assert(string.find(m, "stack overflow"))
    checkerr("error handling", loop)
    assert(math.sin(0) == 0)
    return 15
  })
  assert(msg == 15)

  local f = fun () {
    for ( i = 999900, 1000000, 1 ) { array.unpack([], 0, i - 1) }
  }
  checkerr("too many results", f)

}


do {  -- errors in error handle that not necessarily go forever
  local fun err (n) {   -- function to be used as message handler
    -- generate an error unless n is zero, so that there is a limited
    -- loop of errors
    if ( type(n) != "number" ) {   -- some other error?
      return n   -- report it
    } elseif ( n == 0 ) {
      return "END"   -- that will be the final message
    } else { error(n - 1)   -- does the loop
    }
  }

  local res, msg = xpcall(error, err, 170)
  assert(not res and msg == "END")

  -- too many levels
  local res, msg = xpcall(error, err, 300)
  assert(not res and msg == "C stack overflow")
}


do {
  -- non string messages
  local t = {}
  local res, msg = pcall(fun () { error(t) })
  assert(not res and msg == t)

  res, msg = pcall(fun () { error(null) })
  assert(not res and msg == "<no error object>")

  local fun f() { error{msg='x'} }
  res, msg = xpcall(f, fun (r) { return {msg=r.msg..'y'} })
  assert(msg.msg == 'xy')

  -- 'assert' with extra arguments
  res, msg = pcall(assert, false, "X", t)
  assert(not res and msg == "X")
 
  -- 'assert' with no message
  res, msg = pcall(fun () { assert(false) })
  local line = string.match(msg, "%w+%.lua:(%d+): assertion failed!$")
  assert(tonumber(line) == debug.getinfo(1, "l").currentline - 2)

  -- 'assert' with non-string messages
  res, msg = pcall(assert, false, t)
  assert(not res and msg == t)

  res, msg = pcall(assert, null, null)
  assert(not res and type(msg) == "string")

  -- 'assert' without arguments
  res, msg = pcall(assert)
  assert(not res and string.find(msg, "value expected"))
}

-- xpcall with arguments
local a, b, c = xpcall(string.find, error, "alo", "al")
assert(a and b == 0 and c == 1)
a, b, c = xpcall(string.find, fun (x) { return {} }, true, "al")
assert(not a and type(b) == "table" and c == null)


print("testing tokens in error messages")
checksyntax("syntax error", "", "error", 1)
checksyntax("1.000", "", "1.000", 1)
checksyntax("[a]", "", "[", 1)
checksyntax("'aa'", "", "'aa'", 1)
checksyntax("while << do end", "", "<<", 1)
checksyntax("for >> do end", "", ">>", 1)

-- test invalid non-printable char in a chunk
checksyntax("a\1a = 1", "", "<\\1>", 1)

-- test 255 as first char in a chunk
checksyntax("\255a = 1", "", "<\\255>", 1)

doit('I = load("a=9+"); aaa=3')
assert(_G.aaa==3 and not _G.I)
_G.I,_G.aaa = null
print('+')

local lim = 1000
if ( _soft ) { lim = 100 }
for ( i=1,lim ) {
  doit('a = ')
  doit('a = 4+nil')
}


-- testing syntax limits

local fun testrep (init, rep, close, repc, finalresult) {
  local fun gencode (n) {
    return init .. string.rep(rep, n) .. close .. string.rep(repc, n)
  }
  local res, msg = load(gencode(100))   -- 100 levels is OK
  assert(res)
  if ( (finalresult) ) {
    assert(res() == finalresult)
  }
  local res, msg = load(gencode(500))   -- 500 levels not ok
  assert(not res and (string.find(msg, "too many") or
                      string.find(msg, "overflow")))
}

testrep("local a", ",a", ";", "")    -- local variables
testrep("local a", ",a", "= 1", ",1")    -- local variables initialized
testrep("local a", ",a", "= f()", "")    -- local variables initialized
testrep("local a; a", ",a", "= 1", ",1")    -- multiple assignment
testrep("local a; a=", "{", "0", "}")   -- constructors
testrep("return ", "(", "2", ")", 2)  -- parentheses
-- nested calls  (a(a(a(a(...)))))
testrep("local fun a (x) { return x }; return ", "a(", "2.2", ")", 2.2)
testrep("", "do { ", "", " }")
testrep("", "while (a) { ", "", " }")
testrep("local a; ", "if (a) { } else { ", "", " }")
testrep("", "fun foo () { ", "", " }")
testrep("local a = ''; return ", "a..", "'a'", "", "a")
testrep("local a = 1; return ", "a**", "a", "", 1)

checkmessage("a = f(x" .. string.rep(",x", 260) .. ")", "too many registers")


-- testing other limits

-- upvalues
local lim = 127
local  s = "local fun fooA () {\n  local "
for ( j = 1,lim ) {
  s = s.."a"..j..", "
}
s = s.."b,c\n"
s = s.."local fun fooB () {\n  local "
for ( j = 1,lim ) {
  s = s.."b"..j..", "
}
s = s.."b\n"
s = s.."fun fooC () { return b+c"
local c = 1+2
for ( j = 1,lim ) {
  s = s.."+a"..j.."+b"..j
  c = c + 2
}
s = s.."\n}  } }"
local a,b = load(s)
assert(c > 255 and string.find(b, "too many upvalues") and
       string.find(b, "line 5"))

-- local variables
s = "\nfun foo () {\n  local "
for ( j = 1,200 ) {
  s = s.."a"..j..", "
}
s = s.."b\n"
local a,b = load(s)
assert(string.find(b, "line 2") and string.find(b, "too many local variables"))

mt.__index = oldmm

print('OK')
