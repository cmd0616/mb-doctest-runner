# MoonBit DocTest Runner

> 自动执行 MoonBit 项目文档中的代码示例，防止 README 和文档示例腐化。

## 项目定位

`mb-doctest-runner` 是 MoonBit 生态的**文档示例测试工具**。

它会扫描 Markdown 文档，提取 MoonBit 代码块，将其转换为可执行的测试文件或检查任务，从而验证文档示例是否仍然有效。

通俗地说：

```text
文档里写了示例代码
DocTest Runner 自动跑一遍
示例坏了就报错，并告诉你坏在哪篇文档的哪个代码块
```

## 直接效用

解决的问题非常明确：

1. API 改了，README 示例没改；
2. 文档代码块能看不能用；
3. 用户照着示例运行失败；
4. 维护者不知道哪些文档已经过期。

## 目标用户

- MoonBit 库作者；
- 开源项目维护者；
- 写教程、文档、示例集的人；
- CI 流水线维护者。

## MVP 范围

首版只承诺：

### 1. Markdown 扫描

扫描指定 Markdown 文件，识别：

````markdown
```moonbit
...
```
````

代码块。

### 2. 代码块提取

为每个代码块生成唯一编号，例如：

```text
README.md#block-1
docs/guide.md#block-3
```

### 3. 测试生成

将代码块整理为可编译或可检查的测试输入。

MVP 可以先生成“检查清单”和“测试文件骨架”，不强求完整执行所有复杂示例。

### 4. 失败报告

当示例无法解析、检查或执行时，输出：

```text
文件路径
代码块编号
起始行号
错误信息
```

### 5. CLI 入口

至少提供基本命令形态：

```text
mb-doctest check README.md
mb-doctest check docs/
```

## 非目标

首版不做：

- 多代码块共享复杂上下文；
- hidden setup 语法；
- 自动修复文档代码；
- 完整 CI 平台集成；
- 替代 MoonBit 官方测试系统。

## 对应其他生态

| 生态 | 对应能力 |
|---|---|
| Rust | `rustdoc doctest` |
| Go | `go test` 中的 Example tests |
| Python | 标准库 `doctest` |
| Java/Kotlin | Javadoc / KDoc 示例检查工具 |

本项目对应的是一个成熟生态常见的工具品类，而不是重复造文档系统。

## 目录结构

```text
mb-doctest-runner/
├── README.md
├── docs/
│   ├── architecture.md   # 架构设计
│   ├── usage.md          # 使用指南
│   └── markers.md        # 标记参考
├── block.mbt             # 代码块模型与标记解析
├── markdown.mbt          # Markdown 围栏扫描
├── task.mbt              # 测试任务与状态
├── runner.mbt            # 静态验证执行器
├── report.mbt            # 报告生成
├── config.mbt            # 配置与路径筛选
├── cli.mbt               # 命令解析与编排
├── validator.mbt         # 标记冲突验证
├── filter.mbt            # 任务筛选
├── diff.mbt              # 运行结果比较
├── *_test.mbt            # 单元测试与集成测试
└── examples/
    └── README.md         # 示例说明
```

当前阶段：MVP 已实现，`moon check` 与 `moon test` 均通过，共 85 个测试。

## 验收标准

MVP 完成时至少满足：

1. 能扫描一个 Markdown 文件；
2. 能提取所有 `moonbit` 代码块；
3. 能生成代码块清单；
4. 能输出结构化失败报告；
5. 能对一个示例 README 完成端到端演示；
6. `moon check` 与 `moon test` 通过。
