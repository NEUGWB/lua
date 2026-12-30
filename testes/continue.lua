local function invalid (source, message) {
  local f, err = load(source)
  assert(f == null and string.find(err, message, 1, true), err)
}

invalid("continue", "continue outside loop")
invalid("local function f() { continue }", "continue outside loop")

local n, sum = 0, 0
while (n < 5) {
  n = n + 1
  if (n % 2 == 0) { continue }
  sum = sum + n
}
assert(n == 5 and sum == 9)

sum = 0
for (i = 0, 5) {
  if (i % 2 == 0) { continue }
  sum = sum + i
}
assert(sum == 9)

local seen = []
for (i, value in ipairs([10, 20, 30, 40])) {
  if (i % 2 == 0) { continue }
  array.insert(seen, value)
}
assert(#seen == 2 and seen[0] == 20 and seen[1] == 40)

n, sum = 0, 0
repeat {
  n = n + 1
  if (n % 2 == 0) { continue }
  sum = sum + n
  if (n == 5) { break }
}
assert(n == 5 and sum == 9)

-- Continue starts another iteration with a fresh local scope.
n = 0
repeat {
  local value = n + 1
  n = value
  if (n < 3) { continue }
  break
}
assert(n == 3)

invalid("repeat { continue; local x = 1 until x == 1 }", "syntax error")

-- Continue belongs to the innermost loop and closes escaped upvalues.
local callbacks = []
for (i = 1, 3) {
  for (j = 1, 3) {
    local x = i * 10 + j
    callbacks[#callbacks] = function () { return x }
    if (j < 3) { continue }
    break
  }
}
assert(#callbacks == 9)
for (i = 0, 8) {
  local row = i // 3 + 1
  local col = i % 3 + 1
  assert(callbacks[i]() == row * 10 + col)
}

local closed = 0
local mt = {__close = function () { closed = closed + 1 }}
for (i = 1, 4) {
  local resource <close> = setmetatable({}, mt)
  if (i < 4) { continue }
}
assert(closed == 4)

n = 0
while (n < 4) {
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  continue
}
assert(closed == 8)

n = 0
repeat {
  n = n + 1
  local resource <close> = setmetatable({}, mt)
  if (n < 4) { continue }
  break
}
assert(closed == 12)

print("continue tests OK")
