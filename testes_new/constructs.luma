-- $Id: testes/constructs.lua $
-- See Copyright Notice in file lua.h

;;print "testing syntax";;

local debug = require "debug"


local fun checkload (s, msg) {
  assert(string.find(select(2, load(s)), msg))
}

-- testing semicollons
local a
do { ;;; }
; do { ; a = 3; assert(a == 3) };
;


-- invalid operations should not raise errors when not executed
if ( false ) { a = 3 // 0; a = 0 % 0 }


-- testing priorities

assert(2**3**2 == 2**(3**2));
assert(2**3*4 == (2**3)*4);
assert(2.0**-2 == 1/4 and -2**- -2 == - - -4);
assert(not null and 2 and not(2>3 or 3<2));
assert(-3-1-5 == 0+0-9);
assert(-2**2 == -4 and (-2)**2 == 4 and 2*2-3-1 == 0);
assert(-3%5 == 2 and -3+5 == 2)
assert(2*1+3/3 == 3 and 1+2 .. 3*1 == "33");
assert(not(2+1 > 3*1) and "a".."b" > "a");

assert(0xF0 | 0xCC ^ 0xAA & 0xFD == 0xF4)
assert(0xFD & 0xAA ^ 0xCC | 0xF0 == 0xF4)
assert(0xF0 & 0x0F + 1 == 0x10)

assert(3**4//2**3//5 == 2)

assert(-3+4*5//2**3**2//9+4%10/3 == (-3)+(((4*5)//(2**(3**2)))//9)+((4%10)/3))

assert(not ((true or false) and null))
assert(      true or false  and null)

-- old bug
assert((((1 or false) and true) or false) == true)
assert((((null and true) or false) and true) == false)

local a,b = 1,null;
assert(-(1 or 2) == -1 and (1 and 2)+(-1.25 or -4) == 0.75);
local x = ((b or a)+1 == 2 and (10 or a)+1 == 11); assert(x);
x = (((2<3) or 1) == true and (2<3 and 4) == 4); assert(x);

local x, y = 1, 2;
assert((x>y) and x or y == 2);
x,y=2,1;
assert((x>y) and x or y == 2);

assert(1234567890 == tonumber('1234567890') and 1234567890+1 == 1234567891)

do {   -- testing operators with different kinds of constants
  -- operands to consider:
  --  * fit in register
  --  * constant doesn't fit in register
  --  * floats with integral values
  local operand = {3, 100, 5.0, -10, -5.0, 10000, -10000}
  local operator = {"+", "-", "*", "/", "//", "%", "**",
                    "&", "|", "^", "<<", ">>",
                    "==", "!=", "<", ">", "<=", ">=",}
  for ( _, op in ipairs(operator) ) {
    local f = assert(load(string.format("""return fun (x,y) {
                return x %s y
              }""", op)))();
    for ( _, o1 in ipairs(operand) ) {
      for ( _, o2 in ipairs(operand) ) {
        local gab = f(o1, o2)

        _ENV.XX = o1
        local code = string.format("return XX %s %s", op, o2)
        local res = assert(load(code))()
        assert(res == gab)

        _ENV.XX = o2
        code = string.format("return (%s) %s XX", o1, op)
        res = assert(load(code))()
        assert(res == gab)

        code = string.format("return (%s) %s %s", o1, op, o2)
        res = assert(load(code))()
        assert(res == gab)
      }
    }
  }
  _ENV.XX = null
}


-- silly loops
repeat { if ( 1) { break } }; repeat { if ( true) { break } };
while ( false ) { }; while ( null ) { };

do {  -- test old bug (first name could not be an `upvalue')
 local a; local fun f(x) { x={a=1}; x={x=1}; x={G=1} }
}


do {   -- bug since 5.4.0
  -- create code with a table using more than 256 constants
  local code = ["local x = ["]
  for ( i = 1, 257 ) {
    code[#code] = i .. ".1,"
  }
  code[#code] = "];"
  code = array.concat(code)

  -- add "ret" to the end of that code and checks that
  -- it produces the expected value "val"
  local fun check (ret, val) {
    local code = code .. ret
    code = load(code)
    assert(code() == val)
  }

  check("return (1 ^ (2 or 3))", 1 ^ 2)
  check("return (1 | (2 or 3))", 1 | 2)
  check("return (1 + (2 or 3))", 1 + 2)
  check("return (1 << (2 or 3))", 1 << 2)
}


local fun f (i) {
  if ( type(i) != 'number' ) { return i,'jojo'; };
  if ( i > 0 ) { return i, f(i-1); };
}

x = {f(3), f(5), f(10);};
assert(x[1] == 3 and x[2] == 5 and x[3] == 10 and x[4] == 9 and x[12] == 1);
assert(x[null] == null)
x = {f'alo', f'xixi', null};
assert(x[1] == 'alo' and x[2] == 'xixi' and x[3] == null);
x = {f'alo'..'xixi'};
assert(x[1] == 'aloxixi')
x = {f{}}
assert(x[2] == 'jojo' and type(x[1]) == 'table')


local f = fun (i) {
  if ( i < 10 ) { return 'a';
  } elseif ( i < 20 ) { return 'b';
  } elseif ( i < 30 ) { return 'c';
  };
}

assert(f(3) == 'a' and f(12) == 'b' and f(26) == 'c' and f(100) == null)

for ( i=1,1000 ) { break; };
local n=100;
local i=3;
local t = {};
local a=null
while ( not a ) {
  a=0; for ( i=1,n ) { for ( i=i,1,-1 ) { a=a+1; t[i]=1; }; };
}
assert(a == n*(n+1)/2 and i==3);
assert(t[1] and t[n] and not t[0] and not t[n+1])

fun f(b) {
  local x = 1;
  repeat {
    local a;
    if ( b==1 ) { local b=1; x=10; break
    } elseif ( b==2 ) { x=20; break;
    } elseif ( b==3 ) { x=30;
    } else { local a,b,c,d=math.sin(1); x=x+1;
    }
  if ( x>=12) { break } };
  return x;
};

assert(f(1) == 10 and f(2) == 20 and f(3) == 30 and f(4)==12)


local f = fun (i) {
  if ( i < 10 ) { return 'a'
  } elseif ( i < 20 ) { return 'b'
  } elseif ( i < 30 ) { return 'c'
  } else { return 8
  }
}

assert(f(3) == 'a' and f(12) == 'b' and f(26) == 'c' and f(100) == 8)

local a, b = null, 23
x = {f(100)*2+3 or a, a or b+2}
assert(x[1] == 19 and x[2] == 25)
x = {f=2+3 or a, a = b+2}
assert(x.f == 5 and x.a == 25)

a={y=1}
x = {a.y}
assert(x[1] == 1)

local fun f (i) {
  while ( 1 ) {
    if ( i>0 ) { i=i-1;
    } else { return; };
  };
};

local fun g(i) {
  while ( 1 ) {
    if ( i>0 ) { i=i-1
    } else { return }
  }
}

f(10); g(10);

do {
  fun f () { return 1,2,3; }
  local a, b, c = f();
  assert(a==1 and b==2 and c==3)
  a, b, c = (f());
  assert(a==1 and b==null and c==null)
}

local a,b = 3 and f();
assert(a==1 and b==null)

fun g() { f(); return; };
assert(g() == null)
fun g() { return null or f() }
a,b = g()
assert(a==1 and b==null)

print'+';

do {   -- testing constants
  local prog <const> = """local x <XXX> = 10"""
  checkload(prog, "unknown attribute 'XXX'")

  checkload("""local xxx <const> = 20; xxx = 10""",
             ":1: attempt to assign to const variable 'xxx'")

  checkload("""
    local xx;
    local xxx <const> = 20;
    local yyy;
    local fun foo () {
      local abc = xx + yyy + xxx;
      return fun () { return fun () { xxx = yyy } }
    }
  """, ":6: attempt to assign to const variable 'xxx'")

  checkload("""
    local x <close> = null
    x = io.open()
  """, ":2: attempt to assign to const variable 'x'")
}

f = """
return fun ( a , b , c , d , e ) {
  local x = a >= b or c or ( d and e ) or null
  return x
} , { a = 1 , b = 2 >= 1 , } or { 1 };
"""
f = string.gsub(f, "%s+", "\n");   -- force a SETLINE between opcodes
f,a = load(f)();
assert(a.a == 1 and a.b)

fun g (a,b,c,d,e) {
  if ( not (a>=b or c or d and e or null) ) { return 0; } else { return 1; };
}

local fun h (a,b,c,d,e) {
  while ( (a>=b or c or (d and e) or null) ) { return 1; };
  return 0;
};

assert(f(2,1) == true and g(2,1) == 1 and h(2,1) == 1)
assert(f(1,2,'a') == 'a' and g(1,2,'a') == 1 and h(1,2,'a') == 1)
assert(f(1,2,'a')
!=          -- force SETLINE before nil
null, "")
assert(f(1,2,'a') == 'a' and g(1,2,'a') == 1 and h(1,2,'a') == 1)
assert(f(1,2,null,1,'x') == 'x' and g(1,2,null,1,'x') == 1 and
                                   h(1,2,null,1,'x') == 1)
assert(f(1,2,null,null,'x') == null and g(1,2,null,null,'x') == 0 and
                                     h(1,2,null,null,'x') == 0)
assert(f(1,2,null,1,null) == null and g(1,2,null,1,null) == 0 and
                                   h(1,2,null,1,null) == 0)

assert(1 and 2<3 == true and 2<3 and 'a'<'b' == true)
x = 2<3 and not 3; assert(x==false)
x = 2<1 or (2>1 and 'a'); assert(x=='a')


do {
  local a; if ( null ) { a=1; } else { a=2; };    -- this nil comes as PUSHNIL 2
  assert(a==2)
}

local fun F (a) {
  assert(debug.getinfo(1, "n").name == 'F')
  return a,2,3
}

a,b = F(1)!=null; assert(a == true and b == null);
a,b = F(null)==null; assert(a == true and b == null)

----------------------------------------------------------------
------------------------------------------------------------------

-- sometimes will be 0, sometimes will not...
_ENV.GLOB1 = math.random(0, 1)

-- basic expressions with their respective values
local basiccases = {
  {"null", null},
  {"false", false},
  {"true", true},
  {"10", 10},
  {"(0==_ENV.GLOB1)", 0 == _ENV.GLOB1},
}

local prog

if ( _ENV.GLOB1 == 0 ) {
  basiccases[2][1] = "F"   -- constant false

  prog = """
    local F <const> = false
    if ( %s ) { IX = true }
    return %s
"""
} else {
  basiccases[4][1] = "k10"   -- constant 10

  prog = """
    local k10 <const> = 10
    if ( %s ) { IX = true }
    return %s
  """
}

print('testing short-circuit optimizations (' .. _ENV.GLOB1 .. ')')


-- operators with their respective values
local binops <const> = {
  {" and ", fun (a,b) { if ( not a ) { return a } else { return b } }},
  {" or ", fun (a,b) { if ( a ) { return a } else { return b } }},
}

local cases <const> = {}

-- creates all combinations of '(cases[i] op cases[n-i])' plus
-- 'not(cases[i] op cases[n-i])' (syntax + value)
local fun createcases (n) {
  local res = {}
  for ( i = 1, n - 1 ) {
    for ( _, v1 in ipairs(cases[i]) ) {
      for ( _, v2 in ipairs(cases[n - i]) ) {
        for ( _, op in ipairs(binops) ) {
            local t = {
              "(" .. v1[1] .. op[1] .. v2[1] .. ")",
              op[2](v1[2], v2[2])
            }
            res[#res + 1] = t
            res[#res + 1] = {"not" .. t[1], not t[2]}
        }
      }
    }
  }
  return res
}

-- do not do too many combinations for soft tests
local level = _soft and 3 or 4

cases[1] = basiccases
for ( i = 2, level ) { cases[i] = createcases(i) }
print("+")

local i = 0
for ( n = 1, level ) {
  for ( _, v in pairs(cases[n]) ) {
    local s = v[1]
    local p = load(string.format(prog, s, s), "")
    IX = false
    assert(p() == v[2] and IX == not not v[2])
    i = i + 1
    if ( i % 60000 == 0 ) { print('+') }
  }
}
IX = null
_G.GLOB1 = null
------------------------------------------------------------------

-- testing some syntax errors (chosen through 'gcov')
checkload("for x do", "expected")
checkload("x:call", "expected")

print'OK'
