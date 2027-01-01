# Lua 用户快速上手 Luma

[English version](LUA_TO_LUMA_EN.md)

Luma 基于 Lua 5.5.1，但源码语法已不兼容 Lua。运行时和 C API 大体沿用
Lua；主要变化是独立的 `array` 类型、0 起点的位置，以及更明确的全局写入。
已有 Lua 文件需要修改后保存为 `.luma`，不能只改后缀。

## 先运行起来

在仓库根目录构建并运行：

```sh
make
./luma example.luma
```

Windows 下可运行 `luma.exe example.luma`。若只想用单文件、ANSI C89
构建，可使用 `gcc -O2 -std=c89 -DLUA_USE_C89 -o luma onelua.c -lm`。
`require` 默认查找 `.luma` 文件；对应的搜索路径环境变量是 `LUMA_PATH`
（以及版本化的 `LUMA_PATH_0_1`），不是 `LUA_PATH`。C 模块使用
`LUMA_CPATH` 和 `LUMA_CPATH_0_1`；启动代码使用 `LUMA_INIT` 和
`LUMA_INIT_0_1`。

## 语法对照

| Lua | Luma | 注意 |
| --- | --- | --- |
| `a ~= b` | `a != b` | 旧写法不接受。 |
| `a ^ b`（乘方） | `a ** b` | `^` 现在是按位异或。 |
| `a ~ b`（按位异或） | `a ^ b` | 一元 `~` 仍是按位取反。 |
| `function f(x) ... end` | `fun f(x) { ... }` | 匿名、局部和方法函数也用 `fun`。 |
| `if x then ... elseif y then ... else ... end` | `if (x) { ... } elseif (y) { ... } else { ... }` | 圆括号和花括号必需。 |
| `while x do ... end` | `while (x) { ... }` | 同上。 |
| `for i = 1, 3 do ... end` | `for (i = [1, 3]) { ... }` | 方括号保留闭区间；`for (i = 1, 3)` 不包含 3。 |
| `for i = 5, 0, -2 do ... end` | `for (i = [5, 0, -2]) { ... }` | 步长写在方括号内；依次得到 5、3、1。 |
| `for k, v in pairs(t) do ... end` | `for (k, v in t) { ... }` | 直接遍历 table 先给键，再给值。 |
| `for i, v in ipairs(a) do ... end` | `for (i, v in a) { ... }` | array 下标从 0 开始，也会遍历空洞。 |
| `do ... end` | `do { ... }` | 作用域块。 |
| `repeat ... until cond` | `repeat { ... }` | 变为无条件循环；用 `if (cond) { break }` 退出。 |
| 无 `continue` | `continue` | 支持 `for`、`while`、`repeat`。 |
| 无箭头函数 | `x => x * 2`、`(x, y) => x + y` | 单表达式函数，隐式返回。 |
| 无复合赋值 | `x += 1`、`t.x **= 2` | 算术和位运算均支持；比较运算不支持。 |

空值关键字仍是 Lua 的 `nil`；`null` 现在只是普通名字。

普通数字 `for` 是左闭右开区间：`for (i = 0, #a) { ... }` 遍历 array `a`
的每个下标。方括号形式包含终点，`for (i = [0, #a - 1]) { ... }` 得到
相同的下标。正步长分别以 `<` 和 `<=` 判断终点，负步长分别以 `>` 和
`>=` 判断。闭区间的终点只有恰好走到才会出现；步长为 0 会报错。
内置的 `range()` 迭代器已移除，整数区间直接用数字 `for`。

`and`、`or`、`not` 仍可用，也可以写 `&&`、`||`、`!`；短路和返回值
规则沿用 Lua。长字符串改用 `'''...'''` 或 `"""..."""`，长注释可用
`--'''...'''`、`--"""..."""`；原有的 `--[[...]]` 长注释也仍可用。
`[[text]]` 形式的长字符串已移除；`[[1]]` 现在是嵌套 array 字面量。
完整语法见 [SYNTAX.md](SYNTAX.md)。

自定义顺序比较改用 `__cmp(a, b)`，替代 `__lt` 和 `__le`。返回负数表示
`a < b`，零表示顺序相同，正数表示 `a > b`；返回非数字或 NaN 会报错。
`__eq` 仍独立控制 `==` 和 `!=`。

## table、array 和 0 起点

Lua 常用 table 同时充当映射和序列；Luma 将两者分开：

| 用途 | Lua | Luma |
| --- | --- | --- |
| 映射 | `{name = "Ada"}` | `{name = "Ada"}`，table 只有哈希部分。 |
| 序列 | `{10, 20, 30}` | `[10, 20, 30]`，类型为 `array`。 |
| 序列下标 | `1` 到 `#t` | `0` 到 `#a - 1`。 |
| 序列操作 | `table.insert/remove/sort/concat/unpack` | `array.insert/remove/sort/concat/unpack`；另有 `push/pop/last/create/resize/move/pack/find/findif/removeif`。 |
| 保留末尾 nil 参数 | `table.pack(...)` | `array.pack(...)`，或在变参函数中写 `[...]`。 |

`{10, 20, 30}` 在 Luma 中**仍是 table**，其列表字段仍从键 `1` 开始；
它不会自动变成 array。迁移需要序列语义的代码时，改成方括号并检查
每一个位置参数和返回的位置。`table.create(n)` 只预留哈希容量，不会创建
长度为 `n` 的序列；`table` 库不再提供 `insert`、`sort` 等序列函数。
`table.pack` 也已移除。

`array.find(a, value)` 和 `array.findif(a, predicate)` 返回首个匹配项的
0 起点下标，找不到则返回 `nil`；条件函数只接收 `value`，空洞也会参与查找。
已有的 `array.remove(a, pos)` 仍按下标删除；`array.removeif(a, predicate)`
只删除首个匹配项，返回被删值和下标，找不到返回 `nil, nil`。

table 允许保存 `nil`：`t[k] = nil` 不再删除键，`table.has(t, k)` 可区分
“键存在且值为 nil”和“键不存在”。删除键请用 `table.delete(t, k)`；两个函数
都直接操作 table，不触发 `__index` 或 `__newindex`，`delete` 返回是否真的删掉了键。
遍历会返回值为 `nil` 的键，整数键的 `nil` 值也计入 `#t` 的边界判断。
例如：

```luma
local t = {x = nil}
assert(table.has(t, "x") and not table.has(t, "y"))
assert(table.delete(t, "x") and not table.has(t, "x"))
```

C 侧对应的 `lua_rawhas(L, idx)` 和 `lua_rawdelete(L, idx)` 都消耗栈顶的键，
返回是否存在／是否删除；仅接受 table，不触发元方法。旧代码若用赋 `nil`
清理 table（包括 `_G`、`package.loaded`），应迁移为 `table.delete`。
array 的 `nil` 空洞语义不变。

```luma
local a = array.create(3)     -- 长度 3，三个位置都是空洞
a[0] = "first"
a[2] = "last"
assert(#a == 3 and a[1] == nil)
a:insert(1, "middle")       -- 等价于 array.insert(a, 1, "middle")
assert(#a == 4 and a[1] == "middle")
a:push("end")              -- 末尾追加；array.insert(a, value) 已不支持
assert(a:last() == "end" and a:pop() == "end")

local fun collect(...) { return [...] }
local args = collect(1, nil) -- 长度 2，末尾空洞仍计入长度
local packed = array.pack(1, nil) -- 迁移 table.pack 时也能保留末尾空洞
assert(#packed == 2)
local nested = [[1]]          -- 包含一个 array 的 array
assert(nested[0][0] == 1)
```

array 是动态长度，但普通下标读写必须落在 `[0, #a - 1]` 内；越界会报错，即使底层还有容量。
需要扩容时使用 `array.resize(a, n)`、`array.push` 或 `array.insert`。写入
`nil` 不缩短长度。`for (index, value in a)` 会遍历每个位置，包括空洞；
只接收一个变量时得到下标。table 同样先返回键，再返回值。`pairs` 和 `ipairs`
已移除；自定义 table 或 userdata 可用 `__iter(self)` 返回迭代函数、状态、
初始控制值及可选的关闭值。array 方法通过类型的 `__index`
提供，可写 `a:sort()`；普通代码不能给单个 array 改元表。`tostring(a)`
会展示类似 `[1, "x", nil]` 的内容；循环引用显示为 `<cycle>`。
详见 [ARRAY.md](ARRAY.md)。

array 的 `<`、`<=`、`>`、`>=` 按字典序比较：第一个不同元素决定顺序，
公共前缀相同时较短的 array 更小。空洞排在非空洞值之前。array 的
`==` 仍比较对象身份；两个内容相同但分别创建的 array 并不相等。
`array.sort(a, comp)` 是稳定排序，比较结果相等的元素保持原顺序。
一般输入需要临时索引空间，详见 [ARRAY.md](ARRAY.md)。

字符串和 UTF-8 库的位置参数及返回位置也改为 **0 起点**，例如
`string.sub("abc", 0, 1) == "ab"`、`string.find("abc", "b") == 1`。
负数位置仍从末尾算，`-1` 是最后一个字节；模式的位置捕获 `()` 也从
0 开始。字符串不能直接写 `s[i]`。
详见 [STRING.md](STRING.md)。

## 全局变量

未声明的全局名可以读取，但不能直接赋值；这只是名字的编译期限制，
不妨碍修改它所指向的 table 或 array。`global x` 只让 `x` 可读写，
其他未声明的全局名仍可读、不可写；`global *` 允许所有全局名读写。

```luma
print(math.pi)               -- 读取已有全局名
global total = 0             -- 声明并初始化可写全局名
total += 1
global fun report() { print(total) }

-- 若要临时采用 Lua 式的任意全局写入：
global *
another_name = 1
```

`global<const> *` 可将其他全局名显式设为只读。`global none` **不是**
严格模式，只是声明一个名为 `none` 的全局名。

## array 的 C API

C 侧继续使用 `lua.h`、`lauxlib.h` 和 `lua_` 命名。源码中的 `nil` 在
C API 中仍是 `LUA_TNIL` / `lua_pushnil`；新类型常量是 `LUA_TARRAY`。
以下示例只用 ANSI C 语法：

```c
#include "lua.h"
#include "lauxlib.h"

static int make_numbers (lua_State *L) {
  lua_createarray(L, 3);         /* 压入长度为 3、全是空洞的 array */
  lua_pushinteger(L, 30);
  lua_seti(L, -2, 0);            /* 写入元素 0；弹出 30 */
  lua_pushinteger(L, 10);
  lua_seti(L, -2, 1);
  lua_arrayresize(L, -1, 2);     /* 丢弃末尾空洞 */
  luaL_arraysort(L, -1, 0);      /* 默认升序；0 表示不用比较函数 */
  return 1;                     /* 返回 array：[10, 30] */
}
```

| 接口 | 作用与栈效果 |
| --- | --- |
| `lua_isarray(L, idx)` / `luaL_checktype(L, idx, LUA_TARRAY)` | 检查栈上的值是否为 array。 |
| `lua_createarray(L, n)` | 压入长度为 `n` 的 array，初始元素都是空洞。 |
| `lua_arrayresize(L, idx, n)` / `lua_rawlen(L, idx)` | 调整 / 查询长度；长度包含空洞。 |
| `lua_geti`、`lua_rawgeti` / `lua_seti`、`lua_rawseti` | 按 0 起点的元素下标读 / 写；读取压栈，写入弹出栈顶值。 |
| `luaL_arrayinsert(L, idx, pos)` | 在 `pos` 插入栈顶值并弹出它；后续元素右移。 |
| `luaL_arraypush(L, idx)` | 将栈顶值追加到末尾并弹出它。 |
| `luaL_arrayremove(L, idx, pos)` | 删除该位置并左移后续元素；将被删值（可为 nil）压栈。 |
| `luaL_arraypop(L, idx)` / `luaL_arraylast(L, idx)` | 前者移除并压入末项，后者只压入末项；空 array 都报错。 |
| `luaL_arraymove(L, fromidx, f, e, t, toidx)` | 将源 array 的闭区间 `[f, e]` 复制到目标的 `t` 起始位置；源和目标区间都必须在现有长度内，栈不变。 |
| `luaL_arraysort(L, idx, comp)` | 原地排序，栈不变；`comp == 0` 用默认 `<`，否则传比较函数的栈索引。 |

`idx`、`fromidx`、`toidx` 是 **C 栈索引**，不是 array 元素下标；C 函数
第一个参数仍位于栈索引 `1`。元素下标才从 `0` 开始。对空洞的读取会
得到 nil；读写越界都会报错，不会自动扩容。插入、删除、移动、
排序请使用这些辅助 API，以维护 array 的长度和空洞语义。接口边界及
更多示例见 [ARRAY.md](ARRAY.md) 和 [testes/array_c.c](testes/array_c.c)。

## 让 VS Code 高亮 `.luma`

仓库自带本地扩展 [editors/vscode-luma](editors/vscode-luma/README.md)：

1. 将整个 `editors/vscode-luma` 文件夹复制到 VS Code 用户扩展目录，
   并命名为 `neugwb.luma-language-0.1.0`。Windows 目录为
   `%USERPROFILE%\.vscode\extensions`；macOS/Linux 为
   `~/.vscode/extensions`。
2. 重启 VS Code，打开 `.luma` 文件，确认右下角语言模式显示 **Luma**。

扩展提供语法高亮、注释切换和括号配对；目前不提供诊断、补全或语言服务器。
