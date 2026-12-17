# mb-doctest-runner 使用指南

## 定位

`mb-doctest-runner` 用于检查 MoonBit 项目文档中的 Markdown 代码块。
它扫描 `moonbit` 或 `mb` 语言标记的围栏代码块，根据标记决定执行策略，
并输出可读的测试报告。它的目标与 Rust 的 `rustdoc --test`、Python 的
`doctest` 类似：防止 README 与教程中的示例代码腐化。

当前 MVP 采用静态验证，不调用外部编译器。它验证代码块结构、标记一致性
与期望输出声明，适合作为 CI 中的快速检查层。

## 核心流程

```text
MarkdownDoc → extract_code_blocks → CodeBlock[] → generate_tasks
     → run_all → DocTest[] → render_report
```

## 支持的代码块语言

- `moonbit`
- `mb`

其他语言的代码块会被提取但不会作为文档测试执行。

## 标记

在信息字符串或代码注释中声明标记：

```moonbit
let answer = 42
println(answer)
```

支持的标记见 `docs/markers.md`。

## 配置

配置文件使用简化格式：

```toml
docs = ["**/*.md"]
skip = ["node_modules/**", "_build/**"]
format = "text"
fail_fast = false
```

- `docs`：要扫描的 Markdown 路径模式。
- `skip`：排除的路径模式。
- `format`：`text`、`summary` 或 `json`。
- `fail_fast`：检测到失败后是否提前停止（MVP 中作为元数据）。

glob 支持 `*`、`**` 与 `?`；`**/` 可匹配零层或多级目录。

## CLI

当前 CLI 解析层是纯字符串实现，不依赖平台 IO：

- `check <doc.md> [--format text|json|summary]`：检查单个文档。
- `run <doc.md> [--format ...]`：执行检查并输出报告。
- `list`：列出支持的标记。
- `help`：显示帮助。

库调用者可以使用 `check_document` 与 `check_documents` 直接传入文档内容。
通过 CLI 层执行 `check` 时，宿主需先用 `CliRequest::with_content` 把已加载的
文档正文放进请求；只传路径不会加载文件，因为核心层不执行文件 IO。

## 验证规则

`check` 入口在静态验证之前先做标记验证；一个代码块若存在标记问题，只报告
标记问题，不再重复计入静态验证结果。

- 空代码块：失败。
- 只有注释的代码块：失败（`comment-only`）。
- 没有可执行语句（`let`、`fn main`、`assert`、`println`，均忽略行注释）：失败。
- 声明 `expect=<text>` 但没有输出语句：失败。
- `expect=` 声明为空：`blank-expect` 失败。
- `no_run` / `compile_fail` / `ignore` 同时声明 `expect`：标记冲突失败。
- `ignore`、`no_run`：跳过。
- `compile_fail`：需要 `expect-error` 或 `should_fail` 标记，且必须有真实代码。
- `hidden`：验证存在真实代码，但不作为公开示例展示。

## 报告

- `render_text_report`：完整文本报告，包含按文件统计与失败定位。
- `render_summary_report`：单行摘要与通过率。
- `render_json_like_report`：不依赖 JSON 库的 JSON 风格输出。

## 扩展模块

- `validator`：检查标记之间的语义冲突。
- `filter`：按状态、文件、消息、模式筛选任务。
- `diff`：比较两次运行结果，检测回归与修复。

## 当前边界

MVP 不执行真实 MoonBit 代码，也不读写文件系统。文档内容的加载由上层应用
负责。这样可以让核心逻辑在不同宿主环境中复用，并保持测试稳定。
