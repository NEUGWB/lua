local function invalid (source, message) {
  local f, err = load(source)
  assert(f == null and string.find(err, message, 1, true), err)
}

invalid("repeat { break until true }", "syntax error")
invalid("repeat {", "'}' expected")
assert(assert(load("local until = 7; return until"))() == 7)

local n = 0
repeat {
  n = n + 1
  if (n == 4) { break }
}
assert(n == 4)

local callbacks = []
repeat {
  local x = #callbacks
  callbacks[x] = function () { return x }
  if (x < 3) { continue }
  break
}
for (i = 0, 3) { assert(callbacks[i]() == i) }

local closed = 0
local mt = {__close = function () { closed = closed + 1 }}
n = 0
repeat {
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  if (n < 3) { continue }
  break
}
assert(closed == 3)

-- Return also closes resources in an unconditional loop.
local function earlyreturn () {
  repeat {
    local resource <close> = setmetatable({}, mt)
    return 42
  }
}
assert(earlyreturn() == 42 and closed == 4)

print("repeat tests OK")
