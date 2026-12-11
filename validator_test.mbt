// 标记验证与任务筛选模块测试。

test "标记验证：合法代码块" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  assert_eq(@mb-doctest-runner.block_valid(block), true)
  assert_eq(@mb-doctest-runner.validate_block(block).length(), 0)
}

test "标记验证：no_run 携带期望输出" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::no_run(), "42")
  let issues = @mb-doctest-runner.validate_block(block)
  assert_eq(issues.length() > 0, true)
  assert_eq(issues[0].kind, "no-run-with-expect")
  assert_eq(issues[0].to_text().contains("a.md:1"), true)
}

test "标记验证：compile_fail 携带输出期望" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::compile_fail(), "42")
  let issues = @mb-doctest-runner.validate_block(block)
  assert_eq(@mb-doctest-runner.count_issues_by_kind(issues, "compile-fail-with-expect"), 1)
}

test "标记验证：ignore 携带期望输出" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "42")
  let issues = @mb-doctest-runner.validate_block(block)
  assert_eq(@mb-doctest-runner.count_issues_by_kind(issues, "ignore-with-expect"), 1)
}

test "标记验证：空代码块与空白期望" {
  let empty = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  assert_eq(@mb-doctest-runner.count_issues_by_kind(@mb-doctest-runner.validate_block(empty), "empty-code"), 1)
  let blank = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "   ")
  assert_eq(@mb-doctest-runner.has_empty_expectation(blank), true)
  assert_eq(@mb-doctest-runner.count_issues_by_kind(@mb-doctest-runner.validate_block(blank), "blank-expect"), 1)
}

test "标记验证：批量验证与报告" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let issues = @mb-doctest-runner.validate_blocks([a, b])
  assert_eq(issues.length(), 1)
  let text = @mb-doctest-runner.render_marker_issues(issues)
  assert_eq(text.contains("Marker issues: 1"), true)
  assert_eq(@mb-doctest-runner.render_marker_issues([]), "No marker issues.")
}

test "筛选：按状态与文件" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a, b]))
  assert_eq(@mb-doctest-runner.only_passed(tasks).length(), 1)
  assert_eq(@mb-doctest-runner.only_failed(tasks).length(), 1)
  assert_eq(@mb-doctest-runner.filter_by_status(tasks, @mb-doctest-runner.TestStatus::pending()).length(), 0)
  assert_eq(@mb-doctest-runner.filter_by_file(tasks, "a.md").length(), 1)
  assert_eq(@mb-doctest-runner.exclude_status(tasks, @mb-doctest-runner.TestStatus::failed()).length(), 1)
}

test "筛选：按消息关键词与模式" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "let y = 2", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a, b]))
  assert_eq(@mb-doctest-runner.filter_by_message(tasks, "ignored").length(), 1)
  assert_eq(@mb-doctest-runner.filter_by_mode(tasks, @mb-doctest-runner.BlockMode::ignore()).length(), 1)
  assert_eq(@mb-doctest-runner.filter_by_mode(tasks, @mb-doctest-runner.BlockMode::normal()).length(), 1)
}

test "筛选：空结果与渲染" {
  let tasks : Array[@mb-doctest-runner.DocTest] = []
  assert_eq(@mb-doctest-runner.render_filtered(tasks), "No matching doctests.")
}
