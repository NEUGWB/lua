-- $Id: testes/heavy.lua,v $
-- See Copyright Notice in file lua.h

global <const> *

local fun teststring () {
  print("creating a string too long")
  do {
    local a = "x"
    local st, msg = pcall(fun () {
      while ( true ) {
        a = a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         .. a .. a.. a.. a.. a.. a.. a.. a.. a.. a
         print(string.format("string with %d bytes", #a))
      }
    })
    assert(not st and
      (string.find(msg, "string length overflow") or
       string.find(msg, "not enough memory")))
    print("string length overflow with " .. #a * 100)
  }
  print('+')
}

local fun loadrep (x, what) {
  local p = 1<<20
  local s = string.rep(x, p)
  local count = 0
  local fun f() {
    count = count + p
    if ( count % (0x80*p) == 0 ) {
      io.stderr:write("(", count // 2**20, " M)")
    }
    return s
  }
  local st, msg = load(f, "=big")
  print("\nmemory: ", collectgarbage'count' * 1024)
  msg = string.match(msg, "^[^\n]+")    -- get only first line
  print(string.format("total: 0x%x %s ('%s')", count, what, msg))
  return st, msg
}


local fun controlstruct () {
  print("control structure too long")
  local lim = ((1 << 24) - 2) // 4
  local s = string.rep("a = a + 1\n", lim)
  s = "while (true) { " .. s .. "}"
  assert(load(s))
  print("ok with " .. lim .. " lines")
  lim = lim + 3
  s = string.rep("a = a + 1\n", lim)
  s = "while (true) { " .. s .. "}"
  local st, msg = load(s)
  assert(not st and string.find(msg, "too long"))
  print(msg)
}


local fun manylines () {
  print("loading chunk with too many lines")
  local st, msg = loadrep("\n", "lines")
  assert(not st and string.find(msg, "too many lines"))
  print('+')
}


local fun hugeid () {
  print("loading chunk with huge identifier")
  local st, msg = loadrep("a", "chars")
  assert(not st and 
    (string.find(msg, "lexical element too long") or
     string.find(msg, "not enough memory")))
  print('+')
}

local fun toomanyinst () {
  print("loading chunk with too many instructions")
  local st, msg = loadrep("a = 10; ", "instructions")
  print('+')
}


local fun loadrepfunc (prefix, f) {
  local count = -1
  local fun aux () {
    count = count + 1
    if ( count == 0 ) {
      return prefix
    } else {
      if ( count % (0x100000) == 0 ) {
        io.stderr:write("(", count // 2**20, " M)")
      }
      return f(count)
    }
  }
  local st, msg = load(aux, "k")
  print("\nmemory: ", collectgarbage'count' * 1024)
  msg = string.match(msg, "^[^\n]+")    -- get only first line
  print("expected error: ", msg)
}


local fun toomanyconst () {
  print("loading function with too many constants")
  loadrepfunc("fun foo () { return [0,",
      fun (n) {
        -- convert 'n' to a string in the format [["...",]],
        -- where '...' is a kind of number in base 128
        -- (in a range that does not include either the double quote
        -- and the escape.)
        return string.char(34,
          ((n // 128**0) & 127) + 128,
          ((n // 128**1) & 127) + 128,
          ((n // 128**2) & 127) + 128,
          ((n // 128**3) & 127) + 128,
          ((n // 128**4) & 127) + 128,
          34, 44)
      })
}


local fun toomanystr () {
  local a = {}
  local st, msg = pcall(fun () {
    for ( i = 1, math.huge ) {
      if ( i % (0x100000) == 0 ) {
        io.stderr:write("(", i // 2**20, " M)")
      }
      a[i] = string.pack("I", i)
     }
  })
  local size = #a
  a = collectgarbage'count'
  print("\nmemory:", a * 1024)
  print("expected error:", msg)
  print("size:", size)
}


local fun toomanyidx () {
  local a = {}
  local st, msg = pcall(fun () {
    for ( i = 1, math.huge ) {
      if ( i % (0x100000) == 0 ) {
        io.stderr:write("(", i // 2**20, " M)")
      }
      a[i] = i
     }
  })
  print("\nmemory: ", collectgarbage'count' * 1024)
  print("expected error: ", msg)
  print("size:", #a)
}
  


-- teststring()
-- controlstruct()
-- manylines()
-- hugeid()
-- toomanyinst()
-- toomanyconst()
-- toomanystr()
toomanyidx()

print "OK"
