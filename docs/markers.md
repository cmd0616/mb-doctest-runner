# 文档测试标记参考

标记可以通过两种方式声明：

1. 围栏信息字符串：` ```moonbit ignore `
2. 代码注释：`// doctest: ignore`

信息字符串中的第一个词是语言标识，后续词作为模式标记。
代码注释中的 `// doctest: expect=<text>` 用于声明期望输出。

## 模式标记

| 标记 | 行为 |
| --- | --- |
| 无标记 | 按普通测试验证，要求代码非空且包含可执行语句 |
| `ignore` | 跳过执行，报告为 skipped |
| `no_run` | 只做结构验证，不运行；不能声明输出期望 |
| `compile_fail` | 期望编译失败，代码中需要 `expect-error` 或 `should_fail` |
| `hidden` | 验证代码非空，但通常不在公开文档中显示 |

## 输出期望

使用 `expect=<text>` 声明期望输出：

```moonbit
// doctest: expect=42
let answer = 42
println(answer)
```

验证器会检查：声明期望输出的代码块是否包含 `println` 或 `print` 语句。
如果声明了期望输出但没有输出语句，将报告失败。

## 标记冲突

`validator` 模块会检查以下冲突：

- `no_run` 与 `expect=`：compile-only 代码块不能声明输出期望。
- `compile_fail` 与 `expect=`：应使用 `expect-error` 表达预期失败。
- `ignore` 与 `expect=`：被忽略的示例不应声明输出期望。
- 空代码块：MoonBit 代码块不应为空。
- 空白期望：`expect=` 后不能只有空白。

## 示例

### 普通测试

```moonbit
let a = 1
let b = 2
assert_eq(a + b, 3)
```

### 忽略执行

```moonbit ignore
let x = experimental_api()
```

### 编译失败示例

```moonbit compile_fail
// doctest: expect-error
let x : Int = "not an int"
```

### 仅编译

```moonbit no_run
fn main() {
  println("this block is not executed")
}
```
