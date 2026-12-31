print "testing array library"

local fun checkerror (msg, f, ...) {
  local ok, err = pcall(f, ...)
  assert(not ok and string.find(err, msg, 0, true))
}

print "testing create, resize, and holes"
local a = array.create(10000)
assert(type(a) == "array" and #a == 10000)
assert(a[0] == null and a[9999] == null)
a[0] = 12
a[9999] = 34
assert(#a == 10000 and a[0] == 12 and a[9999] == 34)
array.resize(a, 2)
assert(#a == 2 and a[0] == 12 and a[1] == null)
array.resize(a, 4)
assert(a[2] == null and a[3] == null)
checkerror("non-negative", array.create, -1)
checkerror("non-negative", array.resize, a, -1)

print "testing pack and unpack"
local packed = array.pack(10, null, 30)
assert(#packed == 3 and packed[0] == 10 and packed[1] == null and packed[2] == 30)
assert(select("#", array.unpack(packed)) == 3)
local x, y, z = array.unpack(packed)
assert(x == 10 and y == null and z == 30)
assert(select("#", array.unpack(packed, 1, 0)) == 0)
assert(select("#", array.unpack(packed, 1, 2)) == 2)
checkerror("too many results", array.unpack, [], 0, math.maxinteger)

print "testing insert, remove, and move"
a = [10, 20, 30]
array.insert(a, 1, 15)
assert(#a == 4 and a[0] == 10 and a[1] == 15 and a[2] == 20)
array.insert(a, null)
assert(#a == 5 and a[4] == null)
assert(array.remove(a, 1) == 15 and #a == 4)
assert(array.remove(a) == null and #a == 3)
checkerror("position out of bounds", array.insert, a, 5, 1)
checkerror("position out of bounds", array.remove, a, 3)
assert(array.move(a, 0, 1, 1) == a)
assert(a[0] == 10 and a[1] == 10 and a[2] == 20)
local dest = []
assert(array.move(a, 0, 2, 2, dest) == dest)
assert(#dest == 5 and dest[0] == null and dest[2] == 10 and dest[4] == 20)

print "testing concat and sort"
assert(array.concat(["a", "b", "c"], ",") == "a,b,c")
assert(array.concat(["a", "b", "c"], ",", 1, 2) == "b,c")
checkerror("invalid value", array.concat, ["a", null])
checkerror("array expected", array.sort, {})

local fun checksorted (values, comp) {
  for (i = 1, #values - 1) {
    assert(not comp(values[i], values[i - 1]))
  }
}

local values = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug",
                "Sep", "Oct", "Nov", "Dec"]
array.sort(values)
checksorted(values, fun (x, y) { return x < y })
array.sort(values, fun (x, y) { return x > y })
checksorted(values, fun (x, y) { return x > y })
array.sort([])
array.sort([1])

local fun permutations (values, n) {
  if (n == 1) {
    local copy = array.pack(array.unpack(values))
    array.sort(copy)
    checksorted(copy, fun (x, y) { return x < y })
  } else {
    for (i = 0, n - 1) {
      values[i], values[n - 1] = values[n - 1], values[i]
      permutations(values, n - 1)
      values[i], values[n - 1] = values[n - 1], values[i]
    }
  }
}
permutations([3, 1, 2, 4], 4)
permutations([2, 2, 1, 3], 4)

local limit = _soft and 5000 or 50000
values = array.create(limit)
for (i = 0, limit - 1) { values[i] = math.random() }
array.sort(values)
checksorted(values, fun (x, y) { return x < y })
array.sort(values, fun (x, y) { return x > y })
checksorted(values, fun (x, y) { return x > y })

checkerror("invalid order function", array.sort, [1, 2, 3, 4],
           fun (x, y) { return true })
assert(table.sort == null and table.pack == null and table.unpack == null)
print "OK"
