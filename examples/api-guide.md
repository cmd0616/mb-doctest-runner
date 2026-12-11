# API 使用示例

下面的示例展示 `parse_source` 的基本用法。

```moonbit test
let source = "let x = 1"
let value = parse_source(source)
println(value)
```

这段代码声明了期望输出，文档测试会检查是否存在输出语句。

## 忽略的示例

下面的示例依赖外部服务，因此在文档测试中跳过：

```moonbit ignore
let result = fetch_remote("https://example.com")
println(result)
```

## 仅编译示例

下面的示例只做结构验证，不执行：

```moonbit no_run
fn main() {
  println("compile only")
}
```

## 预期失败的示例

下面的示例故意展示错误用法：

```moonbit compile_fail
// doctest: expect-error
let value : Int = "not an int"
```

## 非 MoonBit 代码块

其他语言的代码块会被忽略：

```json
{"name": "demo"}
```
