local fun test (a) {
  assert(not pcall(array.insert, a, 1, 20))
  array.insert(a, 10); array.insert(a, 1, 20)
  array.insert(a, 0, -1); array.insert(a, 40)
  array.insert(a, #a, 50)
  array.insert(a, 1, -2)
  assert(a[1] == -2 and a["1"] == null)
  assert(not pcall(array.insert, a, -1, 20))
  assert(not pcall(array.insert, a, #a + 1, 20))
  assert(array.remove(a, 0) == -1)
  assert(array.remove(a, 0) == -2)
  assert(array.remove(a, 0) == 10)
  assert(array.remove(a, 0) == 20)
  assert(array.remove(a, 0) == 40)
  assert(array.remove(a, 0) == 50)
  assert(array.remove(a) == null and #a == 0)
  assert(not pcall(array.remove, a, 0))
}

local hash = {n = 0, [-7] = "ban"}
assert(hash.n == 0 and hash[-7] == "ban")
assert(not pcall(array.insert, hash, 10))

a = []
test(a)

a = ['c', 'd']
array.insert(a, 2, 'a')
array.insert(a, 'b')
assert(array.remove(a, 0) == 'c')
assert(array.remove(a, 0) == 'd')
assert(array.remove(a, 0) == 'a')
assert(array.remove(a, 0) == 'b')
assert(array.remove(a) == null and #a == 0)

a = [10, 20, 30, 40]
assert(not pcall(array.remove, a, #a))
assert(not pcall(array.remove, a, -1))
assert(a[#a - 1] == 40)
assert(array.remove(a, #a - 1) == 40)
assert(a[#a - 1] == 30)
assert(array.remove(a, 1) == 20)
assert(a[#a - 1] == 30 and #a == 2)

-- Array operations require a real array, not a table proxy.
local proxy = setmetatable({}, {__len = fun () { return 0 }})
assert(not pcall(array.insert, proxy, 1))
assert(not pcall(array.sort, proxy))
assert(not pcall(array.concat, proxy))
assert(not pcall(array.remove, proxy))
assert(not pcall(array.insert, [], math.maxinteger, 20))
