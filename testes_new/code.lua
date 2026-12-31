-- $Id: testes/code.lua $
-- See Copyright Notice in file lua.h

global <const> *

if ( T==null ) {
  (Message or print)('\n >>> testC not active: skipping opcode tests <<<\n')
  return
}
print "testing code generation and optimizations"

-- to test constant propagation
local k0aux <const> = 0
local k0 <const> = k0aux
local k1 <const> = 1
local k3 <const> = 3
local k6 <const> = k3 + (k3 << k0)
local kFF0 <const> = 0xFF0
local k3_78 <const> = 3.78
local x, k3_78_4 <const> = 10, k3_78 / 4
assert(x == 10)

local kx <const> = "x"

local kTrue <const> = true
local kFalse <const> = false

local kNil <const> = null

-- this code gave an error for the code checker
do {
  local fun f (a) {
  for ( k,v,w in a ) { }
  }
}


-- testing reuse in constant table
local fun listlen (t) {
  local n = 0
  while (t[n + 1] != null) { n += 1 }
  return n
}

local fun listarray (t) {
  local a = []
  for (i = 1, listlen(t)) { a[i - 1] = t[i] }
  return a
}

local fun checkKlist (func, list) {
  local k = T.listk(func)
  assert(listlen(k) == listlen(list))
  for ( i = 1, listlen(k) ) {
    assert(k[i] == list[i] and math.type(k[i]) == math.type(list[i]))
  }
}

local fun foo () {
  local a
  a = k3;
  a = 0; a = 0.0; a = -7 + 7
  a = k3_78/4; a = k3_78_4
  a = -k3_78/4; a = k3_78/4; a = -3.78/4
  a = -3.79/4; a = 0.0; a = -0;
  a = k3; a = 3.0; a = 3; a = 3.0
}

checkKlist(foo, {3.78/4, -3.78/4, -3.79/4})


foo = fun (f, a) {
        f(100 * 1000)
        f(100.0 * 1000)
        f(-100 * 1000)
        f(-100 * 1000.0)
        f(100000)
        f(100000.0)
        f(-100000)
        f(-100000.0)
      }

checkKlist(foo, {100000, 100000.0, -100000, -100000.0})


-- floats x integers
foo = fun (t, a) {
  t[a] = 1; t[a] = 1.0
  t[a] = 1; t[a] = 1.0
  t[a] = 2; t[a] = 2.0
  t[a] = 0; t[a] = 0.0
  t[a] = 1; t[a] = 1.0
  t[a] = 2; t[a] = 2.0
  t[a] = 0; t[a] = 0.0
}

checkKlist(foo, {1, 1.0, 2, 2.0, 0, 0.0})


-- testing opcodes

-- check that 'f' opcodes match '...'
local fun check (f, ...) {
  local arg = {...}
  local c = T.listcode(f)
  for ( i=1, listlen(arg) ) {
    local opcode = string.match(c[i], "%u%w+")
    -- print(arg[i], opcode)
    assert(arg[i] == opcode, string.format("opcode %d: expected %s, got %s", i, tostring(arg[i]), tostring(opcode)))
  }
  assert(c[listlen(arg)+2] == undef)
}


-- check that 'f' opcodes match '...' and that 'f(p) == r'.
local fun checkR (f, p, r, ...) {
  local r1 = f(p)
  assert(r == r1 and math.type(r) == math.type(r1))
  check(f, ...)
}


-- check that 'a' and 'b' has the same opcodes
local fun checkequal (a, b) {
  a = T.listcode(a)
  b = T.listcode(b)
  assert(listlen(a) == listlen(b))
  for ( i = 1, listlen(a) ) {
    a[i] = string.gsub(a[i], '%b()', '')   -- remove line number
    b[i] = string.gsub(b[i], '%b()', '')   -- remove line number
    assert(a[i] == b[i])
  }
}


-- some basic instructions
check(fun () {   -- function does not create upvalues
  (fun () { }){f()}
}, 'CLOSURE', 'NEWTABLE', 'EXTRAARG', 'GETTABUP', 'CALL',
     'SETLIST', 'CALL', 'RETURN0')

check(fun (x) {   -- function creates upvalues
  (fun () { return x }){f()}
}, 'CLOSURE', 'NEWTABLE', 'EXTRAARG', 'GETTABUP', 'CALL',
     'SETLIST', 'CALL', 'RETURN')


-- sequence of LOADNILs
check(fun () {
  local kNil <const> = null
  local a,b,c
  local d; local e;
  local f,g,h;
  d = null; d=null; b=null; a=kNil; c=null;
}, 'LOADNIL', 'RETURN0')

check(fun () {
  local a,b,c,d = 1,1,1,1
  d=null;c=null;b=null;a=null
}, 'LOADI', 'LOADI', 'LOADI', 'LOADI', 'LOADNIL', 'RETURN0')

do {
  local a,b,c,d = 1,1,1,1
  d=null;c=null;b=null;a=null
  assert(a == null and b == null and c == null and d == null)
}


-- single return
check (fun (a,b,c) { return a }, 'RETURN1')


-- infinite loops
check(fun () { while ( kTrue ) { local a = -1 } },
'LOADI', 'JMP', 'RETURN0')

check(fun () { while ( 1 ) { local a = -1 } },
'LOADI', 'JMP', 'RETURN0')

check(fun () { repeat { local x = 1 if ( true ) { break } }},
'LOADI', 'JMP', 'CLOSE', 'JMP', 'RETURN0')


-- concat optimization
check(fun (a,b,c,d) { return a..b..c..d },
  'MOVE', 'MOVE', 'MOVE', 'MOVE', 'CONCAT', 'RETURN1')

-- not
check(fun () { return not not null }, 'LOADFALSE', 'RETURN1')
check(fun () { return not not kFalse }, 'LOADFALSE', 'RETURN1')
check(fun () { return not not true }, 'LOADTRUE', 'RETURN1')
check(fun () { return not not k3 }, 'LOADTRUE', 'RETURN1')

-- direct access to locals
check(fun () {
  local a,b,c,d
  a = b*a
  c.x, a[b] = -((a + d/b - a[b]) ** a.x), b
},
  'LOADNIL',
  'MUL', 'MMBIN',
  'DIV', 'MMBIN', 'ADD', 'MMBIN', 'GETTABLE', 'SUB', 'MMBIN',
  'GETFIELD', 'POW', 'MMBIN', 'UNM', 'SETTABLE', 'SETFIELD', 'RETURN0')


-- direct access to constants
check(fun () {
  local a,b
  local c = kNil
  a[kx] = 3.2
  a.x = b
  a[b] = 'x'
},
  'LOADNIL', 'SETFIELD', 'SETFIELD', 'SETTABLE', 'RETURN0')

-- "get/set table" with numeric indices
check(fun (a) {
  local k255 <const> = 255
  a[1] = a[100]
  a[k255] = a[256]
  a[256] = 5
},
  'GETI', 'SETI',
  'LOADI', 'GETTABLE', 'SETI',
  'LOADI', 'SETTABLE',  'RETURN0')

check(fun () {
  local a,b
  a = a - a
  b = a/a
  b = 5-4
},
  'LOADNIL', 'SUB', 'MMBIN', 'DIV', 'MMBIN', 'LOADI', 'RETURN0')

check(fun () {
  local a,b
  a[kTrue] = false
},
  'LOADNIL', 'LOADTRUE', 'SETTABLE', 'RETURN0')


-- equalities
checkR(fun (a) { if ( a == 1 ) { return 2 } }, 1, 2,
  'EQI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( -4.0 == a ) { return 2 } }, -4, 2,
  'EQI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( a == "hi" ) { return 2 } }, 10, null,
  'EQK', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( a == 10000 ) { return 2 } }, 1, null,
  'EQK', 'JMP', 'LOADI', 'RETURN1')   -- number too large

checkR(fun (a) { if ( -10000 == a ) { return 2 } }, -10000, 2,
  'EQK', 'JMP', 'LOADI', 'RETURN1')   -- number too large

-- comparisons

checkR(fun (a) { if ( -10 <= a ) { return 2 } }, -10, 2,
  'GEI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( 128.0 > a ) { return 2 } }, 129, null,
  'LTI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( -127.0 < a ) { return 2 } }, -127, null,
  'GTI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( 10 < a ) { return 2 } }, 11, 2,
  'GTI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( 129 < a ) { return 2 } }, 130, 2,
  'LOADI', 'LT', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( a >= 23.0 ) { return 2 } }, 25, 2,
  'GEI', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( a >= 23.1 ) { return 2 } }, 0, null,
  'LOADK', 'LE', 'JMP', 'LOADI', 'RETURN1')

checkR(fun (a) { if ( a > 2300.0 ) { return 2 } }, 0, null,
  'LOADF', 'LT', 'JMP', 'LOADI', 'RETURN1')


-- constant folding
local fun checkK (func, val) {
  check(func, 'LOADK', 'RETURN1')
  checkKlist(func, {val})
  assert(func() == val)
}

local fun checkI (func, val) {
  check(func, 'LOADI', 'RETURN1')
  checkKlist(func, {})
  assert(func() == val)
}

local fun checkF (func, val) {
  check(func, 'LOADF', 'RETURN1')
  checkKlist(func, {})
  assert(func() == val)
}

checkF(fun () { return 0.0 }, 0.0)
checkI(fun () { return k0 }, 0)
checkI(fun () { return -k0//1 }, 0)
checkK(fun () { return 3**-1 }, 1/3)
checkK(fun () { return (1 + 1)**(50 + 50) }, 2**100)
checkK(fun () { return (-2)**(31 - 2) }, -0x20000000 + 0.0)
checkF(fun () { return (-k3**0 + 5) // 3.0 }, 1.0)
checkI(fun () { return -k3 % 5 }, 2)
checkF(fun () { return -((2.0**8 + -(-1)) % 8)/2 * 4 - 3 }, -5.0)
checkF(fun () { return -((2**8 + -(-1)) % 8)//2 * 4 - 3 }, -7.0)
checkI(fun () { return 0xF0.0 | 0xCC.0 ^ 0xAA & 0xFD }, 0xF4)
checkI(fun () { return ~(~kFF0 | kFF0) }, 0)
checkI(fun () { return ~~-1024.0 }, -1024)
checkI(fun () { return ((100 << k6) << -4) >> 2 }, 100)
checkK(fun () { return ~(-1 >> 1) }, math.mininteger)

-- borders around MAXARG_sBx ((((1 << 17) - 1) >> 1) == 65535)
local a = 17; local sbx = ((1 << a) - 1) >> 1   -- avoid folding
local border <const> = 65535
checkI(fun () { return border }, sbx)
checkI(fun () { return -border }, -sbx)
checkI(fun () { return border + 1 }, sbx + 1)
checkK(fun () { return border + 2 }, sbx + 2)
checkK(fun () { return -(border + 1) }, -(sbx + 1))

local border <const> = 65535.0
checkF(fun () { return border }, sbx + 0.0)
checkF(fun () { return -border }, -sbx + 0.0)
checkF(fun () { return border + 1 }, (sbx + 1.0))
checkK(fun () { return border + 2 }, (sbx + 2.0))
checkK(fun () { return -(border + 1) }, -(sbx + 1.0))


-- immediate operands
checkR(fun (x) { return x + k1 }, 10, 11, 'ADDI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x - 127 }, 10, -117, 'ADDI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return 128 + x }, 0.0, 128.0,
         'ADDI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x * -127 }, -1.0, 127.0,
         'MULK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return 20 * x }, 2, 40, 'MULK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x ** -2 }, 2, 0.25, 'POWK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x / 40 }, 40, 1.0, 'DIVK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x // 1 }, 10.0, 10.0,
         'IDIVK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x % (100 - 10) }, 91, 1,
         'MODK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return k1 << x }, 3, 8, 'SHLI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x << 127 }, 10, 0, 'SHRI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x << -127 }, 10, 0, 'SHRI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x >> 128 }, 8, 0, 'SHRI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x >> -127 }, 8, 0, 'SHRI', 'MMBINI', 'RETURN1')
checkR(fun (x) { return x & 1 }, 9, 1, 'BANDK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return 10 | x }, 1, 11, 'BORK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return -10 ^ x }, -1, 9, 'BXORK', 'MMBINK', 'RETURN1')

-- K operands in arithmetic operations
checkR(fun (x) { return x + 0.0 }, 1, 1.0, 'ADDK', 'MMBINK', 'RETURN1')
--  check(function (x) return 128 + x end, 'ADDK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x * -10000 }, 2, -20000,
         'MULK', 'MMBINK', 'RETURN1')
--  check(function (x) return 20 * x end, 'MULK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x ** 0.5 }, 4, 2.0, 'POWK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x / 2.0 }, 4, 2.0, 'DIVK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x // 10000 }, 10000, 1,
         'IDIVK', 'MMBINK', 'RETURN1')
checkR(fun (x) { return x % (100.0 - 10) }, 91, 1.0,
         'MODK', 'MMBINK', 'RETURN1')

-- no foldings (and immediate operands)
check(fun () { return -0.0 }, 'LOADF', 'UNM', 'RETURN1')
check(fun () { return k3/0 }, 'LOADI', 'DIVK', 'MMBINK', 'RETURN1')
check(fun () { return 0%0 }, 'LOADI', 'MODK', 'MMBINK', 'RETURN1')
check(fun () { return -4//0 }, 'LOADI', 'IDIVK', 'MMBINK', 'RETURN1')
check(fun (x) { return x >> 2.0 }, 'LOADF', 'SHR', 'MMBIN', 'RETURN1')
check(fun (x) { return x << 128 }, 'LOADI', 'SHL', 'MMBIN', 'RETURN1')
check(fun (x) { return x & 2.0 }, 'LOADF', 'BAND', 'MMBIN', 'RETURN1')

-- basic 'for' loops
check(fun () { for ( i = -10, 10.5 ) { } },
'LOADI', 'LOADK', 'LOADI', 'FORPREP', 'FORLOOP', 'RETURN0')
check(fun () { for ( i = 0xfffffff, 10.0, 1 ) { } },
'LOADK', 'LOADF', 'LOADI', 'FORPREP', 'FORLOOP', 'RETURN0')

-- bug in constant folding for 5.1
check(fun () { return -null }, 'LOADNIL', 'UNM', 'RETURN1')


check(fun () {
  local a,b,c
  b[c], a = c, b
  b[a], a = c, b
  a, b = c, a
  a = a
},
  'LOADNIL',
  'MOVE', 'MOVE', 'SETTABLE',
  'MOVE', 'MOVE', 'MOVE', 'SETTABLE',
  'MOVE', 'MOVE', 'MOVE',
  -- no code for a = a
  'RETURN0')


-- x == nil , x ~= nil
-- checkequal(function (b) if (a==nil) then a=1 end; if a~=nil then a=1 end end,
--            function () if (a==9) then a=1 end; if a~=9 then a=1 end end)

-- check(function () if a==nil then a='a' end end,
-- 'GETTABUP', 'EQ', 'JMP', 'SETTABUP', 'RETURN')

do {   -- tests for table access in upvalues
  local t
  check(fun () { t[kx] = t.y }, 'GETTABUP', 'SETTABUP')
  check(fun (a) { t[a()] = t[a()] },
  'MOVE', 'CALL', 'GETUPVAL', 'MOVE', 'CALL',
  'GETUPVAL', 'GETTABLE', 'SETTABLE')
}

-- de morgan
checkequal(fun () { local a, b; if ( not (a or b) ) { b=a } },
           fun () { local a, b; if ( (not a and not b) ) { b=a } })

checkequal(fun (l) { local a; return 0 <= a and a <= l },
           fun (l) { local a; return not (not(a >= 0) or not(a <= l)) })


check(fun (a, b) {
        while ( a ) {
          if ( b ) { break } else { a = a + 1 }
        }
      },
'TEST', 'JMP', 'TEST', 'JMP', 'JMP', 'CLOSE', 'JMP', 'ADDI', 'MMBINI', 'JMP', 'RETURN0')

check(fun () {
        do {
          goto exit   -- don't need to close
          local x <close> = null
          goto exit   -- must close
        }
        ::exit::
      }, 'JMP', 'CLOSE', 'LOADNIL', 'TBC',
           'CLOSE', 'JMP', 'CLOSE', 'RETURN')

checkequal(fun () { return 6 or true or null },
           fun () { return k6 or kTrue or kNil })

checkequal(fun () { return 6 and true or null },
           fun () { return k6 and kTrue or kNil })


do {   -- string constants
  local k0 <const> = "00000000000000000000000000000000000000000000000000"
  local fun f1 () {
    local k <const> = k0
    return fun () {
             return fun () { return k }
           }
  }

  local f2 = f1()
  local f3 = f2()
  assert(f3() == k0)
  checkK(f3, k0)
  -- string is not needed by other functions
  assert(T.listk(f1)[1] == null)
  assert(T.listk(f2)[1] == null)
}


do {   -- check number of available registers
  -- 1 register for local + 1 for function + 252 arguments
  local source = "local a; return a(" .. string.rep("a, ", 252) .. "a)"
  local prog = T.listcode(assert(load(source)))
  -- maximum valid register is 254
  for ( i = 1, 254 ) {
    assert(string.find(prog[2 + i], "MOVE%s*" .. i))
  }
  -- one more argument would need register #255 (but that is reserved)
  source = "local a; return a(" .. string.rep("a, ", 253) .. "a)"
  local _, msg = load(source)
  assert(string.find(msg, "too many registers"))
}


do {   -- basic check for SETLIST
  -- create a list constructor with 50 elements
  local source = "local a; return {" .. string.rep("a, ", 50) .. "}"
  local func = assert(load(source))
  local code = array.concat(listarray(T.listcode(func)), "\n")
  local _, count = string.gsub(code, "SETLIST", "")
  -- code uses only 1 SETLIST for the constructor
  assert(count == 1)
}


do {   print("testing code for integer limits")
  local fun checkints (n) {
    local source = string.format(
      "local a = {[true] = 0X%x}; return a[true]", n)
    local f = assert(load(source))
    checkKlist(f, {n})
    assert(f() == n)
    f = load(string.dump(f))
    assert(f() == n)
  }

  checkints(math.maxinteger)
  checkints(math.mininteger)
  checkints(-1)

}

print 'OK'

