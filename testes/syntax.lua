assert(null == null and type(null) == "nil")
local holes = [null, 2]
assert(holes[0] == null and #holes == 2)
assert(2 != 3 and not (2 != 2))
assert((5 ^ 3) == 6)
assert((2 ** 3) == 8)
assert((2 ** 3 ** 2) == 512)  -- exponentiation is right associative
assert((-2 ** 2) == -4)
assert((2 ** -2) == 0.25)
assert((2 * 3 ** 2) == 18)
assert((1 + 2 ^ 3) == 0)  -- bitwise xor has lower priority than addition
assert((~1) == -2)  -- unary bitwise not remains available
assert((0 && 7) == 7 and (null || 9) == 9)
assert((!null) == true and (!0) == false and (!!false) == false)
assert((false || 2 && 3) == 3)
assert((true or false && false) == true)
assert((false && error("unexpected call")) == false)
assert((true || error("unexpected call")) == true)
assert((1 != 2) && !(1 != 1))
assert((6 & 3) == 2 and (4 | 1) == 5)

local function invalid (source) {
  assert(load(source) == null, source)
}

invalid("return 1 ~= 2")
invalid("return 2 ~ 3")
invalid("return 1 ! 2")
assert(not pcall(function () { return 2 ^ 3.5 }))
assert(assert(load("local nil = 7; return nil"))() == 7)

print("syntax tests OK")
