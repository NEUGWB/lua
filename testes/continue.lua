local function invalid (source, message)
  local f, err = load(source)
  assert(f == null and string.find(err, message, 1, true), err)
end

invalid("continue", "continue outside loop")
invalid("local function f() continue end", "continue outside loop")

local n, sum = 0, 0
while n < 5 do
  n = n + 1
  if n % 2 == 0 then continue end
  sum = sum + n
end
assert(n == 5 and sum == 9)

sum = 0
for i = 0, 5 do
  if i % 2 == 0 then continue end
  sum = sum + i
end
assert(sum == 9)

local seen = []
for i, value in ipairs([10, 20, 30, 40]) do
  if i % 2 == 0 then continue end
  array.insert(seen, value)
end
assert(#seen == 2 and seen[0] == 20 and seen[1] == 40)

n, sum = 0, 0
repeat
  n = n + 1
  if n % 2 == 0 then continue end
  sum = sum + n
until n == 5
assert(n == 5 and sum == 9)

-- The condition can use locals declared before continue.
n = 0
repeat
  local value = n + 1
  n = value
  if n < 3 then continue end
until value == 3
assert(n == 3)

-- A repeat continue cannot skip a local needed at the condition.
invalid("repeat continue; local x = 1 until x == 1", "jumps into the scope")

-- Continue belongs to the innermost loop and closes escaped upvalues.
local callbacks = []
for i = 1, 3 do
  for j = 1, 3 do
    local x = i * 10 + j
    callbacks[#callbacks] = function () return x end
    if j < 3 then continue end
    break
  end
end
assert(#callbacks == 9)
for i = 0, 8 do
  local row = i // 3 + 1
  local col = i % 3 + 1
  assert(callbacks[i]() == row * 10 + col)
end

local closed = 0
local mt = {__close = function () closed = closed + 1 end}
for i = 1, 4 do
  local resource <close> = setmetatable({}, mt)
  if i < 4 then continue end
end
assert(closed == 4)

n = 0
while n < 4 do
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  continue
end
assert(closed == 8)

n = 0
repeat
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  continue
until n == 4
assert(closed == 12)

print("continue tests OK")
