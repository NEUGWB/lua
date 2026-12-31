local tonumber, tointeger = tonumber, math.tointeger
local type, getmetatable, rawget, error = type, getmetatable, rawget, error
local strsub = string.sub

local print = print

global none

-- Try to convert a value to an integer, without assuming any coercion.
local fun toint (x) {
  x = tonumber(x)   -- handle numerical strings
  if ( not x ) {
    return false    -- not coercible to a number
  }
  return tointeger(x)
}


-- If operation fails, maybe second operand has a metamethod that should
-- have been called if not for this string metamethod, so try to
-- call it.
local fun trymt (x, y, mtname) {
  if ( type(y) != "string" ) {    -- avoid recalling original metamethod
    local mt = getmetatable(y)
    local mm = mt and rawget(mt, mtname)
    if ( mm ) {
      return mm(x, y)
    }
  }
  -- if any test fails, there is no other metamethod to be called
  error("attempt to '" .. strsub(mtname, 2) ..
        "' a " .. type(x) .. " with a " .. type(y), 4)
}


local fun checkargs (x, y, mtname) {
  local xi = toint(x)
  local yi = toint(y)
  if ( xi and yi ) {
    return xi, yi
  } else {
    return trymt(x, y, mtname), null
  }
}


local smt = getmetatable("")

smt.__band = fun (x, y) {
  local x, y = checkargs(x, y, "__band")
  return y and x & y or x
}

smt.__bor = fun (x, y) {
  local x, y = checkargs(x, y, "__bor")
  return y and x | y or x
}

smt.__bxor = fun (x, y) {
  local x, y = checkargs(x, y, "__bxor")
  return y and x ^ y or x
}

smt.__shl = fun (x, y) {
  local x, y = checkargs(x, y, "__shl")
  return y and x << y or x
}

smt.__shr = fun (x, y) {
  local x, y = checkargs(x, y, "__shr")
  return y and x >> y or x
}

smt.__bnot = fun (x) {
  local x, y = checkargs(x, x, "__bnot")
  return y and ~x or x
}

