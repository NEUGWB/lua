-- Translate the original tests without changing testes/*.lua.
-- Run with this fork's Lua: lua tools/translate_tests.lua

local fun slice(s, first, last) {
  if (last <= first) { return "" }
  return string.sub(s, first, last - 1)
}

local fun char(s, i) { return slice(s, i, i + 1) }
local fun starts(s, i, prefix) { return slice(s, i, i + #prefix) == prefix }

local fun tokenize(src) {
  local tokens = []
  local i = 0
  while (i < #src) {
    local first = i
    local c = char(src, i)
    if (string.match(c, "%s")) { i += 1 }
    elseif (c == "-" and char(src, i + 1) == "-") {
      i += 2
      local equals = string.match(slice(src, i, #src), "^%[(=*)%[")
      if (equals != null) {
        local open = "[" .. equals .. "["
        local close = "]" .. equals .. "]"
        i += #open
        local pos = string.find(src, close, i, true)
        i = pos and pos + #close or #src
      }
      else {
        while (i < #src and char(src, i) != "\n" and char(src, i) != "\r") { i += 1 }
      }
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "comment"}
    }
    elseif (c == "[" and string.match(slice(src, i, #src), "^%[(=*)%[")) {
      local equals = string.match(slice(src, i, #src), "^%[(=*)%[")
      local open = "[" .. equals .. "["
      local close = "]" .. equals .. "]"
      i += #open
      local pos = string.find(src, close, i, true)
      i = pos and pos + #close or #src
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "long"}
    }
    elseif (starts(src, i, '"""') or starts(src, i, "'''")) {
      local quote = slice(src, i, i + 3)
      local pos = string.find(src, quote, i + 3, true)
      i = pos and pos + 3 or #src
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "long"}
    }
    elseif (c == '"' or c == "'") {
      i += 1
      while (i < #src) {
        if (char(src, i) == "\\") { i += 2 }
        else {
          local next = char(src, i)
          i += 1
          if (next == c) { break }
        }
      }
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "string"}
    }
    elseif (string.match(c, "[A-Za-z_]")) {
      i += 1
      while (i < #src and string.match(char(src, i), "[A-Za-z_0-9]")) { i += 1 }
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "name"}
    }
    elseif (string.match(c, "[0-9]")) {
      i += 1
      while (i < #src and string.match(char(src, i), "[A-Za-z_0-9%.]")) { i += 1 }
      tokens[#tokens] = {text = slice(src, first, i), start = first, finish = i, kind = "number"}
    }
    else {
      local op = c
      local operators = ["...", "==", "~=", "<=", ">=", "<<", ">>", "//", "..", "::"]
      for (j = 0, #operators - 1) {
        local candidate = operators[j]
        if (starts(src, i, candidate)) { op = candidate; break }
      }
      i += #op
      tokens[#tokens] = {text = op, start = first, finish = i, kind = "op"}
    }
  }
  return tokens
}

local fun translate(src) {
  local tokens, edits, stack, consumed = [], [], [], {}
  local all = tokenize(src)
  for (i = 0, #all - 1) {
    if (all[i].kind != "comment") { tokens[#tokens] = all[i] }
  }
  local fun put(first, last, value) {
    edits[#edits] = {start = first, finish = last, text = value, order = #edits}
  }
  local fun before(t, value) { put(t.start, t.start, value) }
  local fun after(t, value) { put(t.finish, t.finish, value) }
  local fun replace(t, value) { put(t.start, t.finish, value) }
  local fun findWord(from, word) {
    local depth = 0
    for (j = from, #tokens - 1) {
      local s = tokens[j].text
      if (s == "(" or s == "[" or s == "{") { depth += 1 }
      elseif (s == ")" or s == "]" or s == "}") { depth -= 1 }
      if (depth == 0 and s == word) { return j }
    }
    return -1
  }
  local fun matchingParen(from) {
    local depth = 0
    for (j = from, #tokens - 1) {
      local s = tokens[j].text
      if (s == "(") { depth += 1 }
      if (s == ")") {
        depth -= 1
        if (depth == 0) { return j }
      }
    }
    return -1
  }
  for (i = 0, #tokens - 1) {
    if (consumed[i]) { continue }
    local t, s, prev = tokens[i], tokens[i].text, tokens[i - 1]
    if (t.kind == "long" and char(s, 0) == "[") {
      local equals = string.match(s, "^%[(=*)%[")
      local delim = #equals + 2
      local body = slice(s, delim, #s - delim)
      local quote = (starts(body, 0, '"') or slice(body, #body - 1, #body) == '"' or
                     string.find(body, '"""', 0, true)) and "'''" or '"""'
      if (string.find(body, quote, 0, true)) { error("long string contains both triple-quote delimiters") }
      replace(t, quote .. body .. quote)
      continue
    }
    if (s == "nil") { replace(t, "null") }
    if (s == "~=") { replace(t, "!=") }
    if (s == "^") { replace(t, "**") }
    if (s == "~" and prev != null) {
      local binary = ((prev.kind == "name" or prev.kind == "number" or prev.kind == "string" or prev.kind == "long") and
                      prev.text != "return" and prev.text != "then" and prev.text != "do" and
                      prev.text != "and" and prev.text != "or" and prev.text != "not") or
                     prev.text == ")" or prev.text == "]" or prev.text == "}"
      if (binary) { replace(t, "^") }
    }
    if (s == "function") {
      replace(t, "fun")
      local j = i + 1
      while (j < #tokens and tokens[j].text != "(") { j += 1 }
      if (j < #tokens) {
        local close = matchingParen(j)
        if (close >= 0) { after(tokens[close], " {"); stack[#stack] = "function" }
      }
    }
    elseif (s == "if" or s == "elseif") {
      local j = findWord(i + 1, "then")
      if (j >= 0) {
        if (s == "elseif" and stack[#stack - 1] == "if") { before(t, "} ") }
        after(t, " (")
        replace(tokens[j], ") {")
        consumed[j] = true
        if (s == "if") { stack[#stack] = "if" }
      }
    }
    elseif (s == "else" and stack[#stack - 1] == "if") { replace(t, "} else {") }
    elseif (s == "while" or s == "for") {
      local j = findWord(i + 1, "do")
      if (j >= 0) {
        after(t, " (")
        replace(tokens[j], ") {")
        consumed[j] = true
        stack[#stack] = s
      }
    }
    elseif (s == "repeat") { after(t, " {"); stack[#stack] = "repeat" }
    elseif (s == "until" and stack[#stack - 1] == "repeat") {
      replace(t, "if (")
      local depth, finish = 0, -1
      for (j = i + 1, #tokens - 1) {
        local n = tokens[j]
        if (depth == 0 and (n.text == ";" or n.text == "end" or n.text == ")" or n.text == "}")) {
          finish = n.start
          break
        }
        if (n.text == "(" or n.text == "[" or n.text == "{") { depth += 1 }
        elseif (n.text == ")" or n.text == "]" or n.text == "}") { depth -= 1 }
        local gap = slice(src, tokens[j - 1].finish, n.start)
        if (depth == 0 and string.find(gap, "\n", 0, true)) {
          finish = tokens[j - 1].finish
          break
        }
      }
      if (finish < 0) { finish = #src }
      put(finish, finish, ") { break } }")
      array.remove(stack)
    }
    elseif (s == "do") { after(t, " {"); stack[#stack] = "do" }
    elseif (s == "end" and #stack > 0) { replace(t, "}"); array.remove(stack) }
  }
  array.sort(edits, fun(a, b) {
    if (a.start != b.start) { return a.start > b.start }
    if (a.finish != b.finish) { return a.finish > b.finish }
    return a.order < b.order
  })
  for (i = 0, #edits - 1) {
    local e = edits[i]
    src = slice(src, 0, e.start) .. e.text .. slice(src, e.finish, #src)
  }
  return src
}

local fun renameName(src, oldName, newName) {
  local names = tokenize(src)
  for (i = #names - 1, 0, -1) {
    local t = names[i]
    if (t.kind == "name" and t.text == oldName) {
      src = slice(src, 0, t.start) .. newName .. slice(src, t.finish, #src)
    }
  }
  return src
}

local fun readFile(path) {
  local f = assert(io.open(path, "rb"))
  local contents = assert(f:read("*a"))
  assert(f:close())
  return contents
}

-- The old JavaScript reader decoded malformed UTF-8 as U+FFFD. One upstream
-- fixture contains such bytes; keep the generated files byte-for-byte equal.
local fun decodedSource(src) {
  if (utf8.len(src) != null) { return src }
  local parts, i = [], 0
  while (i < #src) {
    local b = string.byte(src, i)
    if (b < 128) { parts[#parts] = char(src, i); i += 1 }
    else {
      local count = 0
      if (b >= 194 and b <= 223) { count = 1 }
      elseif (b >= 224 and b <= 239) { count = 2 }
      elseif (b >= 240 and b <= 244) { count = 3 }
      if (count == 0) { parts[#parts] = "\239\191\189"; i += 1 }
      else {
        local j = 1
        while (j <= count and i + j < #src) {
          local next = string.byte(src, i + j)
          local valid = next >= 128 and next <= 191
          if (j == 1) {
            if (b == 224) { valid = next >= 160 and next <= 191 }
            elseif (b == 237) { valid = next >= 128 and next <= 159 }
            elseif (b == 240) { valid = next >= 144 and next <= 191 }
            elseif (b == 244) { valid = next >= 128 and next <= 143 }
          }
          if (not valid) { break }
          j += 1
        }
        if (j == count + 1) { parts[#parts] = slice(src, i, i + j) }
        else { parts[#parts] = "\239\191\189" }
        i += j
      }
    }
  }
  return array.concat(parts)
}

local fun writeFile(path, contents) {
  local f = assert(io.open(path, "wb"))
  assert(f:write(contents))
  assert(f:close())
}

local fun replaceLiteral(src, oldText, newText, all) {
  local pos = string.find(src, oldText, 0, true)
  assert(pos != null, "migration text not found: " .. oldText)
  if (not all) { return slice(src, 0, pos) .. newText .. slice(src, pos + #oldText, #src) }
  local parts, start = [], 0
  while (pos != null) {
    parts[#parts] = slice(src, start, pos)
    parts[#parts] = newText
    start = pos + #oldText
    pos = string.find(src, oldText, start, true)
  }
  parts[#parts] = slice(src, start, #src)
  return array.concat(parts)
}

local fun applyFixes(src, fixes, file) {
  if (fixes == null) { return src }
  for (i = 0, #fixes - 1) {
    local fix = fixes[i]
    if (fix[0] == "l" or fix[0] == "a") {
      src = replaceLiteral(src, fix[1], fix[2], fix[0] == "a")
    }
    else {
      local pos, oldText, newText = fix[1], fix[2], fix[3]
      assert(slice(src, pos, pos + #oldText) == oldText,
             "migration context changed: " .. file .. " rule " .. i ..
             " at " .. pos .. ", expected " .. string.format("%q", oldText) ..
             ", got " .. string.format("%q", slice(src, pos, pos + #oldText)))
      src = slice(src, 0, pos) .. newText .. slice(src, pos + #oldText, #src)
    }
  }
  return src
}

local sep = slice(package.config, 0, 1)
local toolDir = string.match(arg[0] or "", "^(.*[/\\])") or ("tools" .. sep)
local rootDir = toolDir .. ".." .. sep
local sourceDir = rootDir .. "testes" .. sep
local outputDir = arg[1] or (rootDir .. "testes_new" .. sep)
if (slice(outputDir, #outputDir - 1, #outputDir) != sep) { outputDir = outputDir .. sep }
assert(not string.find(sourceDir, '"', 0, true) and
       not string.find(outputDir, '"', 0, true), "quotes in paths are unsupported")
local command
if (sep == "\\") {
  command = 'dir /b /a-d "' .. sourceDir .. '*.lua"'
  os.execute('if not exist "' .. outputDir .. '" mkdir "' .. outputDir .. '"')
}
else {
  command = 'ls -1 "' .. sourceDir .. '"*.lua'
  os.execute('mkdir -p "' .. outputDir .. '"')
}

local fixes = assert(loadfile(toolDir .. "translate_tests_fixes.lua"))()
local modern = { ["array.lua"] = true, ["blocks.lua"] = true,
  ["compound.lua"] = true, ["continue.lua"] = true,
  ["legacy_syntax.lua"] = true, ["longstrings.lua"] = true,
  ["repeat.lua"] = true, ["syntax.lua"] = true }
local pipe = assert(io.popen(command, "r"))
while (true) {
  local name = pipe:read("*l")
  if (name == null) { break }
  if (sep != "\\") { name = string.match(name, "([^/]+)$") }
  local src = decodedSource(readFile(sourceDir .. name))
  if (name == "api.lua" or name == "strings.lua") { src = renameName(src, "null", "null_ptr") }
  if (name == "goto.lua") { src = renameName(src, "fun", "closure") }
  local output = modern[name] and renameName(src, "function", "fun") or translate(src)
  if (name == "nextvar.lua") {
    local first = assert(string.find(output, "local fun printTable (t) {", 0, true))
    local last = assert(string.find(output, "-- test size operation on tables with nils", first, true))
    output = slice(output, 0, first) .. readFile(toolDir .. "nextvar_hash.lua") .. slice(output, last, #output)
    first = assert(string.find(output, "local fun test (a) {\r\n  assert(not pcall(table.insert", 0, true))
    last = assert(string.find(output, "\r\nprint('+')\r\n\r\na = {}", first, true))
    output = slice(output, 0, first) .. readFile(toolDir .. "nextvar_array.lua") .. slice(output, last, #output)
  }
  output = applyFixes(output, fixes[name], name)
  if (name == "sort.lua") { output = readFile(toolDir .. "sort_array.lua") }
  writeFile(outputDir .. name, output)
}
assert(pipe:close())
