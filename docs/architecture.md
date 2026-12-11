# mb-doctest-runner 架构说明

## 1. 项目定位

`mb-doctest-runner` 是 MoonBit 生态的文档示例测试工具。它扫描 Markdown 文档，提取 MoonBit 代码块，把它们转换成可检查或可执行的测试任务，从而发现已经腐化的文档示例。

一句话定位：

> 让 README 里的 MoonBit 代码块像测试一样被自动检查。

## 2. 项目边界

本项目不是：

- Markdown 渲染器；
- 文档生成器；
- MoonBit 官方测试系统替代品；
- 自动修复文档的工具。

MVP 聚焦于：

```text
扫描 → 提取 → 生成检查任务 → 输出报告
```

## 3. 核心用户

| 用户 | 使用场景 |
|---|---|
| 库作者 | 检查 README 示例是否还能运行 |
| 项目维护者 | CI 中检查文档代码块 |
| 教程作者 | 保证教程示例与代码同步 |
| 赛事/教学项目 | 避免申报书、README 示例过期 |

## 4. MVP 能力

### 4.1 Markdown 扫描

识别如下代码块：

````markdown
```moonbit
// code
```
````

记录：

- 文件路径；
- 起始行号；
- 代码块编号；
- 代码内容。

### 4.2 代码块模型

```text
CodeBlock {
  file
  block_id
  start_line
  content
}
```

### 4.3 检查任务生成

MVP 中每个代码块生成一个任务：

```text
DocTestTask {
  block
  mode: ParseOnly | CompileCheck | Execute
}
```

首版优先支持：

- `ParseOnly`
- `CompileCheck`

### 4.4 报告输出

失败时输出：

```text
README.md#block-2:18
error: unresolved identifier
```

## 5. 总体架构

```text
Markdown Files
      │
      ▼
Markdown Scanner
      │
      ▼
CodeBlock Extractor
      │
      ▼
Task Generator
      │
      ▼
Task Runner
      │
      ▼
Report Writer
```

## 6. 核心数据流

1. 用户指定 Markdown 文件或目录；
2. `Markdown Scanner` 逐行扫描；
3. `CodeBlock Extractor` 提取 `moonbit` 代码块；
4. `Task Generator` 为每个代码块生成检查任务；
5. `Task Runner` 调用检查逻辑；
6. `Report Writer` 输出成功/失败报告。

## 7. 模块分工

| 模块 | 职责 |
|---|---|
| `markdown.mbt` | Markdown 行扫描 |
| `block.mbt` | 代码块模型与编号 |
| `task.mbt` | 检查任务模型 |
| `runner.mbt` | 调度检查任务 |
| `report.mbt` | 输出结构化报告 |
| `cli.mbt` | 命令行入口 |

## 8. 关键设计决策

### 8.1 代码块必须有稳定编号

使用：

```text
README.md#block-1
```

保证报告可定位。

### 8.2 先检查，不先执行

完整执行 MoonBit 代码块依赖运行环境与依赖解析。  
MVP 先做解析/编译检查，能稳定落地。

### 8.3 报告优先面向 CI

报告格式简单清晰，便于人类阅读，也便于后续接入 CI。

## 9. 扩展点

- 支持隐藏代码块；
- 支持代码块之间共享上下文；
- 支持期望输出断言；
- 支持生成测试文件；
- 接入 `moon test`；
- GitHub Action / CI 集成。

## 10. 验收标准

- 能扫描一个 Markdown 文件；
- 能提取 `moonbit` 代码块；
- 能生成代码块清单；
- 能输出失败报告；
- 有一个示例 README 可演示；
- `moon check` / `moon test` 通过。
