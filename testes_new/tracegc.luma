-- track collections


local M = {}

-- import list
local stderr, collectgarbage = io.stderr, collectgarbage

-- the debug version of setmetatable does not create any object (such as
-- a '__metatable' string), and so it is more appropriate to be used in
-- a finalizer
local setmetatable = require"debug".setmetatable

global none

local active = false


-- each time a table is collected, remark it for finalization on next
-- cycle
local mt = {}
fun mt.__gc (o) {
  stderr:write'.'    -- mark progress
  if ( active ) {
    setmetatable(o, mt)   -- remark object for finalization
  }
}


fun M.start () {
  if ( not active ) {
    active = true
    setmetatable({}, mt)    -- create initial object
  }
}


fun M.stop () {
  if ( active ) {
    active = false
    collectgarbage()   -- call finalizer for the last time
  }
}

return M
