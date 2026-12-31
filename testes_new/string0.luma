assert(string.byte("abc") == 97)
assert(string.byte("abc", 0) == 97)
assert(string.byte("abc", 1) == 98)
assert(string.byte("abc", -1) == 99)
local past = string.byte("abc", 3)
assert(past == null)
assert(string.sub("abc", 0, 1) == "ab")
assert(string.sub("abc", 1) == "bc")
assert(string.sub("abc", -2, -1) == "bc")
assert(string.sub("abc", 2, 1) == "")
assert(string.sub("abc", -9, 9) == "abc")
assert(string.sub("", 0, -1) == "")
assert(string.find("abcabc", "bc") == 1)
assert(select(2, string.find("abcabc", "bc")) == 2)
assert(string.find("abc", "") == 0)
assert(string.find("abc", "", 3) == 3)
assert(string.find("abc", "", 4) == null)
local empty_start, empty_end = string.find("abc", "")
assert(empty_start == 0 and empty_end == -1)
assert(string.find("abcabc", "bc", 2) == 4)
assert(string.match("abc", "()b") == 1)
assert(string.match("abc", "b()") == 2)
local f = string.gmatch("ab", "()(%a)")
local i, c = f()
assert(i == 0 and c == "a")
i, c = f()
assert(i == 1 and c == "b")
assert(f() == null)
assert(string.unpack("B", "abc") == 97)
assert(select(2, string.unpack("B", "abc")) == 1)
assert(select(2, string.unpack("B", "abc", 2)) == 3)
assert(select(2, string.unpack("B", "abc", -1)) == 3)
assert(utf8.len("abc") == 3)
assert(utf8.codepoint("abc", 0) == 97)
assert(utf8.codepoint("abc", 1) == 98)
assert(utf8.offset("abc", 1) == 0)
assert(utf8.offset("abc", 2) == 1)
assert(utf8.offset("abc", -1) == 2)
local u = "a\xC3\xA9"
assert(utf8.len(u) == 2)
assert(utf8.codepoint(u, 1) == 0xE9)
assert(utf8.offset(u, 2) == 1)
local upos = {}
local uvalues = {}
for ( p, v in utf8.codes(u) ) {
  upos[#upos + 1] = p
  uvalues[#uvalues + 1] = v
}
assert(upos[1] == 0 and uvalues[1] == 97)
assert(upos[2] == 1 and uvalues[2] == 0xE9 and upos[3] == null)
local valid, bad = utf8.len("a\xFF", 0)
assert(valid == null and bad == 1)
local positions = {}
for ( pos in utf8.codes("abc") ) {
  positions[#positions + 1] = pos
}
assert(positions[1] == 0 and positions[2] == 1 and positions[3] == 2)
print("zero-based string tests OK")
