-- $Id: testes/big.lua $
-- See Copyright Notice in file lua.h

if ( _soft ) {
  return 'a'
}

print "testing large tables"

local debug = require"debug" 

local lim = 2**18 + 1000
local prog = []
for ( i = 1, lim ) { prog[#prog] = i }
prog = "local y = [0," .. array.concat(prog, ",") .. "]\n" ..
       "X = y\n" ..
       ("assert(X[%d] == %d)\n"):format(lim - 1, lim - 1) ..
       "return 0"

local env = {string = string, assert = assert}
local f = assert(load(prog, null, null, env))

f()
assert(env.X[lim - 1] == lim - 1 and env.X[lim] == lim)
for ( k in pairs(env) ) { env[k] = undef }

-- yields during accesses larger than K (in RK)
setmetatable(env, {
  __index = fun (t, n) { coroutine.yield('g'); return _G[n] },
  __newindex = fun (t, n, v) { coroutine.yield('s'); _G[n] = v },
})

X = null
local co = coroutine.wrap(f)
assert(co() == 's')
assert(co() == 'g')
assert(co() == 'g')
assert(co() == 0)

assert(X[lim - 1] == lim - 1 and X[lim] == lim)

-- errors in accesses larger than K (in RK)
getmetatable(env).__index = fun () { }
getmetatable(env).__newindex = fun () { }
local e, m = pcall(f)
assert(not e and m:find("global 'X'"))

-- errors in metamethods 
getmetatable(env).__newindex = fun () { error("hi") }
local e, m = xpcall(f, debug.traceback)
assert(not e and m:find("'newindex'"))

f, X = null

coroutine.yield'b'

if ( 2**32 == 0 ) {   -- (small integers) {   

print "testing string length overflow"

local repstrings = 192          -- number of strings to be concatenated
local ssize = math.ceil(2.0**32 / repstrings) + 1   -- size of each string

assert(repstrings * ssize > 2.0**32)  -- it should be larger than maximum size

local longs = string.rep("\0", ssize)   -- create one long string

-- create function to concatenate 'repstrings' copies of its argument
local rep = assert(load(
  "local a = ...; return " .. string.rep("a", repstrings, "..")))

local a, b = pcall(rep, longs)   -- call that function

-- it should fail without creating string (result would be too large)
assert(not a and string.find(b, "overflow"))

}   -- }

print'OK'

return 'a'
