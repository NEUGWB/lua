assert('''hello''' == "hello")
assert("""hello""" == "hello")
assert('''"double"''' == '"double"')
assert("""'single'""" == "'single'")
assert('''a\nb''' == "a\\nb")  -- long strings do not process escapes
assert('''
first
second''' == "first\nsecond")
assert("""one
two""" == "one\ntwo")
assert('' == "" and "" == '')
assert('''''' == "")  -- empty long string
assert('''a''b''' == "a''b")
assert("""a""b""" == 'a""b')

--""" A long comment can continue across lines.
This is not Lua code.
"""
--''' A single-quoted long comment works too.
Neither is this.
'''
--[[ Bracketed long comments also work.
This is not Lua code either.
]]
--[=[ Their equals-delimited form remains valid.
Neither is this. ]=]
assert(type([[1]]) == "array")
assert(load("--[[ old syntax is still a long comment\nreturn 7") == null)
assert(load("--[[ comment\n]] return 7")() == 7)
assert(load("return '''unfinished") == null)
assert(load('return """unfinished') == null)
assert(load('--"""unfinished') == null)
assert(load("--'''unfinished") == null)
print("long string tests OK")
