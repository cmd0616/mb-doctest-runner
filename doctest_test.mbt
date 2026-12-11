// DocTest Runner 核心模块单元测试。

test "模式：静态构造与文本" {
  assert_eq(@mb-doctest-runner.BlockMode::normal().to_text(), "test")
  assert_eq(@mb-doctest-runner.BlockMode::ignore().to_text(), "ignore")
  assert_eq(@mb-doctest-runner.BlockMode::compile_fail().to_text(), "compile-fail")
  assert_eq(@mb-doctest-runner.BlockMode::hidden().to_text(), "hidden")
  assert_eq(@mb-doctest-runner.BlockMode::no_run().to_text(), "no-run")
}

test "模式：是否执行" {
  assert_eq(@mb-doctest-runner.BlockMode::normal().runs(), true)
  assert_eq(@mb-doctest-runner.BlockMode::ignore().runs(), false)
  assert_eq(@mb-doctest-runner.BlockMode::compile_fail().runs(), true)
  assert_eq(@mb-doctest-runner.BlockMode::hidden().runs(), true)
  assert_eq(@mb-doctest-runner.BlockMode::no_run().runs(), false)
}

test "模式：从标记解析" {
  assert_eq(@mb-doctest-runner.parse_mode("ignore") == @mb-doctest-runner.BlockMode::ignore(), true)
  assert_eq(@mb-doctest-runner.parse_mode("compile_fail") == @mb-doctest-runner.BlockMode::compile_fail(), true)
  assert_eq(@mb-doctest-runner.parse_mode("no-run") == @mb-doctest-runner.BlockMode::no_run(), true)
  assert_eq(@mb-doctest-runner.parse_mode("unknown") == @mb-doctest-runner.BlockMode::normal(), true)
}

test "代码块：构造与属性" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "README.md", 10, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "",
  )
  assert_eq(block.is_moonbit(), true)
  assert_eq(block.is_runnable(), true)
  assert_eq(block.line_count(), 1)
  assert_eq(block.location(), "README.md:10")
  assert_eq(block.summary().contains("moonbit"), true)
}

test "代码块：语言别名 mb" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "a.md", 1, "mb", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "",
  )
  assert_eq(block.is_moonbit(), true)
}

test "代码块：非 MoonBit 语言" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "a.md", 1, "rust", "fn main() {}", @mb-doctest-runner.BlockMode::normal(), "",
  )
  assert_eq(block.is_moonbit(), false)
  assert_eq(block.is_runnable(), false)
}

test "代码块：空代码不可执行" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "",
  )
  assert_eq(block.is_runnable(), false)
}

test "代码块：ignore 模式不可执行" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "",
  )
  assert_eq(block.is_runnable(), false)
}

test "代码块：提取期望输出" {
  let code = "// doctest: expect=42\nlet x = 42\nprintln(x)"
  assert_eq(@mb-doctest-runner.find_expectation(code), "42")
}

test "代码块：无期望输出" {
  assert_eq(@mb-doctest-runner.find_expectation("let x = 1"), "")
}

test "代码块：提取执行标记" {
  let code = "// doctest: ignore\nlet x = 1"
  assert_eq(@mb-doctest-runner.find_mode_marker(code), "ignore")
}

test "文本工具：trim" {
  assert_eq(@mb-doctest-runner.trim_text("  hello  "), "hello")
  assert_eq(@mb-doctest-runner.trim_text("\tfoo\r\n"), "foo")
}

test "Markdown：文档属性" {
  let doc = @mb-doctest-runner.MarkdownDoc::new("README.md", "line1\nline2\nline3")
  assert_eq(doc.line_count(), 3)
  assert_eq(doc.is_empty(), false)
  let empty = @mb-doctest-runner.MarkdownDoc::new("empty.md", "")
  assert_eq(empty.is_empty(), true)
}

test "Markdown：围栏检测" {
  assert_eq(@mb-doctest-runner.is_fence_start("```moonbit"), true)
  assert_eq(@mb-doctest-runner.is_fence_start("  ```moonbit test"), true)
  assert_eq(@mb-doctest-runner.is_fence_start("plain text"), false)
  assert_eq(@mb-doctest-runner.is_fence_end("```"), true)
  assert_eq(@mb-doctest-runner.is_fence_end("~~~"), true)
}

test "Markdown：围栏信息解析" {
  let info = @mb-doctest-runner.parse_fence_info("moonbit ignore")
  assert_eq(info.0, "moonbit")
  assert_eq(info.1 == @mb-doctest-runner.BlockMode::ignore(), true)
  let plain = @mb-doctest-runner.parse_fence_info("rust")
  assert_eq(plain.0, "rust")
  assert_eq(plain.1 == @mb-doctest-runner.BlockMode::normal(), true)
}

test "Markdown：提取单个代码块" {
  let text = "# Title\n\n```moonbit\nlet x = 1\nprintln(x)\n```\n\nDone."
  let doc = @mb-doctest-runner.MarkdownDoc::new("a.md", text)
  let blocks = @mb-doctest-runner.extract_code_blocks(doc)
  assert_eq(blocks.length(), 1)
  assert_eq(blocks[0].language, "moonbit")
  assert_eq(blocks[0].line, 4)
  assert_eq(blocks[0].code.contains("let x = 1"), true)
}

test "Markdown：提取多个代码块" {
  let text = "```moonbit\nlet a = 1\n```\n\ntext\n\n```rust\nfn main() {}\n```\n\n```mb\nlet b = 2\n```"
  let doc = @mb-doctest-runner.MarkdownDoc::new("a.md", text)
  let blocks = @mb-doctest-runner.extract_code_blocks(doc)
  assert_eq(blocks.length(), 3)
  let moonbit = @mb-doctest-runner.extract_moonbit_blocks(doc)
  assert_eq(moonbit.length(), 2)
}

test "Markdown：代码块行数与统计" {
  let text = "```moonbit\nlet a = 1\nlet b = 2\n```\n```moonbit ignore\nlet c = 3\n```"
  let doc = @mb-doctest-runner.MarkdownDoc::new("a.md", text)
  assert_eq(@mb-doctest-runner.count_fences(doc), 4)
  assert_eq(@mb-doctest-runner.count_runnable_blocks(doc), 1)
}

test "Markdown：未闭合围栏不产生代码块" {
  let text = "```moonbit\nlet x = 1\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("a.md", text)
  assert_eq(@mb-doctest-runner.extract_code_blocks(doc).length(), 0)
}

test "Markdown：多文档提取" {
  let a = @mb-doctest-runner.MarkdownDoc::new("a.md", "```moonbit\nlet x = 1\n```")
  let b = @mb-doctest-runner.MarkdownDoc::new("b.md", "```moonbit\nlet y = 2\n```")
  let blocks = @mb-doctest-runner.extract_from_docs([a, b])
  assert_eq(blocks.length(), 2)
  assert_eq(blocks[0].file, "a.md")
  assert_eq(blocks[1].file, "b.md")
}

test "任务：状态文本" {
  assert_eq(@mb-doctest-runner.TestStatus::pending().to_text(), "pending")
  assert_eq(@mb-doctest-runner.TestStatus::passed().to_text(), "passed")
  assert_eq(@mb-doctest-runner.TestStatus::failed().to_text(), "failed")
  assert_eq(@mb-doctest-runner.TestStatus::skipped().to_text(), "skipped")
}

test "任务：从代码块生成" {
  let block = @mb-doctest-runner.CodeBlock::new(
    "a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "",
  )
  let tasks = @mb-doctest-runner.generate_tasks([block])
  assert_eq(tasks.length(), 1)
  assert_eq(tasks[0].id, 1)
  assert_eq(tasks[0].location(), "a.md:1")
  assert_eq(tasks[0].status == @mb-doctest-runner.TestStatus::pending(), true)
  assert_eq(tasks[0].describe().contains("doctest[1]"), true)
}

test "任务：仅生成可执行任务" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "let y = 2", @mb-doctest-runner.BlockMode::ignore(), "")
  let tasks = @mb-doctest-runner.generate_runnable_tasks([a, b])
  assert_eq(tasks.length(), 1)
}

test "验证：可执行内容检测" {
  assert_eq(@mb-doctest-runner.has_executable_content("let x = 1"), true)
  assert_eq(@mb-doctest-runner.has_executable_content("fn main() {}"), true)
  assert_eq(@mb-doctest-runner.has_executable_content("just a comment"), false)
}

test "验证：错误与输出标记" {
  assert_eq(@mb-doctest-runner.expects_error("// doctest: expect-error"), true)
  assert_eq(@mb-doctest-runner.expects_error("let x = 1"), false)
  assert_eq(@mb-doctest-runner.produces_output("println(1)"), true)
  assert_eq(@mb-doctest-runner.produces_output("let x = 1"), false)
}

test "验证：普通模式通过" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::passed(), true)
}

test "验证：空代码块失败" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::failed(), true)
  assert_eq(outcome.message.contains("empty"), true)
}

test "验证：无可执行语句失败" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "just text", @mb-doctest-runner.BlockMode::normal(), "")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::failed(), true)
}

test "验证：期望输出但无输出语句失败" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "42")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::failed(), true)
  assert_eq(outcome.message.contains("output"), true)
}

test "验证：期望输出且有输出语句通过" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "println(42)", @mb-doctest-runner.BlockMode::normal(), "42")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::passed(), true)
}

test "验证：ignore 模式跳过" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "")
  let outcome = @mb-doctest-runner.verify_block(block)
  assert_eq(outcome.status == @mb-doctest-runner.TestStatus::skipped(), true)
}

test "验证：compile_fail 模式" {
  let good = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "// doctest: expect-error\nlet x = 1", @mb-doctest-runner.BlockMode::compile_fail(), "")
  let bad = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::compile_fail(), "")
  assert_eq(@mb-doctest-runner.verify_block(good).status == @mb-doctest-runner.TestStatus::passed(), true)
  assert_eq(@mb-doctest-runner.verify_block(bad).status == @mb-doctest-runner.TestStatus::failed(), true)
}

test "验证：hidden 模式" {
  let good = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::hidden(), "")
  let bad = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::hidden(), "")
  assert_eq(@mb-doctest-runner.verify_block(good).status == @mb-doctest-runner.TestStatus::passed(), true)
  assert_eq(@mb-doctest-runner.verify_block(bad).status == @mb-doctest-runner.TestStatus::failed(), true)
}

test "验证：非 MoonBit 代码块跳过" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "rust", "fn main() {}", @mb-doctest-runner.BlockMode::normal(), "")
  assert_eq(@mb-doctest-runner.verify_block(block).status == @mb-doctest-runner.TestStatus::skipped(), true)
}

test "执行：批量运行与统计" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a, b]))
  assert_eq(@mb-doctest-runner.task_count(tasks), 2)
  assert_eq(@mb-doctest-runner.count_by_status(tasks, @mb-doctest-runner.TestStatus::passed()), 1)
  assert_eq(@mb-doctest-runner.count_by_status(tasks, @mb-doctest-runner.TestStatus::failed()), 1)
  assert_eq(@mb-doctest-runner.all_passed(tasks), false)
  assert_eq(@mb-doctest-runner.find_failed(tasks).length(), 1)
  assert_eq(@mb-doctest-runner.pass_rate(tasks), 500)
}

test "执行：空任务通过率与清单" {
  let tasks : Array[@mb-doctest-runner.DocTest] = []
  assert_eq(@mb-doctest-runner.pass_rate(tasks), 0)
  assert_eq(@mb-doctest-runner.all_passed(tasks), true)
  assert_eq(@mb-doctest-runner.render_task_list(tasks), "")
  assert_eq(@mb-doctest-runner.run_report(tasks).contains("Total: 0"), true)
}

test "执行：跳过任务仍视为通过" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  assert_eq(@mb-doctest-runner.all_passed(tasks), true)
  assert_eq(@mb-doctest-runner.task_summary(tasks).contains("Skipped: 1"), true)
}

test "围栏：波浪线围栏与编译失败标记" {
  assert_eq(@mb-doctest-runner.is_fence_start("~~~moonbit"), false)
  let info = @mb-doctest-runner.parse_fence_info("moonbit compile_fail")
  assert_eq(info.1 == @mb-doctest-runner.BlockMode::compile_fail(), true)
}
