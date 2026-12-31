-- $Id: testes/cstack.lua $
-- See Copyright Notice in file lua.h


local tracegc = require"tracegc"

print"testing stack overflow detection"

-- Segmentation faults in these tests probably result from a C-stack
-- overflow. To avoid these errors, you should set a smaller limit for
-- the use of C stack by Lua, by changing the constant 'LUAI_MAXCCALLS'.
-- Alternatively, you can ensure a larger stack for the program.


local fun checkerror (msg, f, ...) {
  local s, err = pcall(f, ...)
  assert(not s and string.find(err, msg))
}

do {  print("testing stack overflow in message handling")
  local count = 0
  local fun loop (x, y, z) {
    count = count + 1
    return 1 + loop(x, y, z)
  }
  tracegc.stop()    -- __gc should not be called with a full stack
  local res, msg = xpcall(loop, loop)
  tracegc.start()
  assert(msg == "error in error handling")
  print("final count: ", count)
}


-- bug since 2.5 (C-stack overflow in recursion inside pattern matching)
do {  print("testing recursion inside pattern matching")
  local fun f (size) {
    local s = string.rep("a", size)
    local p = string.rep(".?", size)
    return string.match(s, p)
  }
  local m = f(80)
  assert(#m == 80)
  checkerror("too complex", f, 2000)
}


do {  print("testing stack-overflow in recursive 'gsub'")
  local count = 0
  local fun foo () {
    count = count + 1
    string.gsub("a", ".", foo)
  }
  checkerror("stack overflow", foo)
  print("final count: ", count)

  print("testing stack-overflow in recursive 'gsub' with metatables")
  local count = 0
  local t = setmetatable({}, {__index = foo})
  foo = fun () {
    count = count + 1
    string.gsub("a", ".", t)
  }
  checkerror("stack overflow", foo)
  print("final count: ", count)
}


do {   -- bug in 5.4.0
  print("testing limits in coroutines inside deep calls")
  local count = 0
  local lim = 1000
  local fun stack (n) {
    if ( n > 0 ) { return stack(n - 1) + 1
    } else { coroutine.wrap(fun () {
           count = count + 1
           stack(lim)
         })()
    }
  }

  local st, msg = xpcall(stack, fun () { return "ok" }, lim)
  assert(not st and msg == "ok")
  print("final count: ", count)
}


do {    -- bug since 5.4.0
  local count = 0
  print("chain of 'coroutine.close'")
  -- create N coroutines forming a list so that each one, when closed,
  -- closes the previous one. (With a large enough N, previous Lua
  -- versions crash in this test.)
  local coro = false
  for ( i = 1, 1000 ) {
    local previous = coro
    coro = coroutine.create(fun() {
      local cc <close> = setmetatable({}, {__close=fun() {
        count = count + 1
        if ( previous ) {
          assert(coroutine.close(previous))
        }
      }})
      coroutine.yield()   -- leaves 'cc' pending to be closed
    })
    assert(coroutine.resume(coro))  -- start it and run until it yields
  }
  local st, msg = coroutine.close(coro)
  assert(not st and string.find(msg, "C stack overflow"))
  print("final count: ", count)
}


do {
  print("nesting of resuming yielded coroutines")
  local count = 0

  local fun body () {
    coroutine.yield()
    local f = coroutine.wrap(body)
    f();  -- start new coroutine (will stop in previous yield)
    count = count + 1
    f()   -- call it recursively
  }

  local f = coroutine.wrap(body)
  f()
  assert(not pcall(f))
  print("final count: ", count)
}


do {    -- bug in 5.4.2
  print("nesting coroutines running after recoverable errors")
  local count = 0
  local fun foo() {
    count = count + 1
    pcall(1)   -- create an error
    -- running now inside 'precover' ("protected recover")
    coroutine.wrap(foo)()   -- call another coroutine
  }
  checkerror("C stack overflow", foo)
  print("final count: ", count)
}


if ( T ) {
  print("testing stack recovery")
  local N = 0      -- trace number of calls
  local LIM = -1   -- will store N just before stack overflow

  -- trace stack size; after stack overflow, it should be
  -- the maximum allowed stack size.
  local stack1
  local dummy

  local fun err(msg) {
    assert(string.find(msg, "stack overflow"))
    local _, stacknow = T.stacklevel()
    assert(stacknow == stack1 + 200)
  }

  -- When LIM==-1, the 'if' is not executed, so this function only
  -- counts and stores the stack limits up to overflow.  Then, LIM
  -- becomes N, and then the 'if' code is run when the stack is
  -- full. Then, there is a stack overflow inside 'xpcall', after which
  -- the stack must have been restored back to its maximum normal size.
  local fun f() {
    dummy, stack1 = T.stacklevel()
    if ( N == LIM ) {
      xpcall(f, err)
      local _, stacknow = T.stacklevel()
      assert(stacknow == stack1)
      return
    }
    N = N + 1
    f()
  }

  local topB, sizeB   -- top and size Before overflow
  local topA, sizeA   -- top and size After overflow
  topB, sizeB = T.stacklevel()
  tracegc.stop()    -- __gc should not be called with a full stack
  xpcall(f, err)
  tracegc.start()
  topA, sizeA = T.stacklevel()
  -- sizes should be comparable
  assert(topA == topB and sizeA < sizeB * 2)
  print(string.format("maximum stack size: %d", stack1))
  LIM = N      -- will stop recursion at maximum level
  N = 0        -- to count again
  tracegc.stop()    -- __gc should not be called with a full stack
  f()
  tracegc.start()
  print"+"
}


do {
  -- bug in 5.5.0: Stack overflow when adjusting varargs allow access to
  -- unitialized varargs, resulting in invalid memory access. Beware
  -- that this code is very fragile, as it requires a stack overflow
  -- to happen in a very specific point; any change in the stack contents
  -- can invalidate it.

  local debug = require "debug"

  -- binary search to find stack "size"
  local i, j = 1, (1 << 22)
  while ( j - i > 1 ) {
    local m = (i + j) // 2
    if ( pcall(array.unpack, [], 0, m - 1) ) {  -- no stack overflow?
      i = m
    } else {
      j = m
    }
  }

  -- Will raise an overflow when copying its fixed parameters
  local fun foo (_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _,
                      _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _,
                      ...) {
  }

  -- message handler
  local fun err (msg) {
    -- stack overflow entering 'foo'
    assert(string.find(msg, "stack overflow") and
           debug.getinfo(2, "n").name == "foo")
    -- varargs not set yet: Access should return nil
    return debug.getlocal(2, -10000) or 2001
  }

  local st, msg = xpcall(fun () { foo(array.unpack([], 0, i - 41)) }, err)
  assert(not st and msg == 2001)
}

print'OK'
