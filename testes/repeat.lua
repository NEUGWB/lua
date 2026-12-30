local function invalid (source, message)
  local f, err = load(source)
  assert(f == null and string.find(err, message, 1, true), err)
end

invalid("repeat break until true", "syntax error")
invalid("repeat", "'end' expected")
assert(assert(load("local until = 7; return until"))() == 7)

local n = 0
repeat
  n = n + 1
  if n == 4 then break end
end
assert(n == 4)

local callbacks = []
repeat
  local x = #callbacks
  callbacks[x] = function () return x end
  if x < 3 then continue end
  break
end
for i = 0, 3 do assert(callbacks[i]() == i) end

local closed = 0
local mt = {__close = function () closed = closed + 1 end}
n = 0
repeat
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  if n < 3 then continue end
  break
end
assert(closed == 3)

-- Return also closes resources in an unconditional loop.
local function earlyreturn ()
  repeat
    local resource <close> = setmetatable({}, mt)
    return 42
  end
end
assert(earlyreturn() == 42 and closed == 4)

print("repeat tests OK")
