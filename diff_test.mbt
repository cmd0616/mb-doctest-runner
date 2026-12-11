// 运行结果比较模块测试。

test "差异：状态变化判定" {
  let change = @mb-doctest-runner.StatusChange::new(
    "a.md:1", @mb-doctest-runner.TestStatus::passed(), @mb-doctest-runner.TestStatus::failed(),
  )
  assert_eq(change.is_regression(), true)
  assert_eq(change.is_fix(), false)
  assert_eq(change.to_text().contains("passed -> failed"), true)
}

test "差异：修复判定" {
  let change = @mb-doctest-runner.StatusChange::new(
    "a.md:1", @mb-doctest-runner.TestStatus::failed(), @mb-doctest-runner.TestStatus::passed(),
  )
  assert_eq(change.is_fix(), true)
  assert_eq(change.is_regression(), false)
}

test "差异：相同结果无变化" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  let changes = @mb-doctest-runner.compare_results(tasks, tasks)
  assert_eq(changes.length(), 0)
  assert_eq(@mb-doctest-runner.render_diff_report(changes), "No status changes.")
}

test "差异：检测回归" {
  let good = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let bad = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let before = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([good]))
  let after = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([bad]))
  let changes = @mb-doctest-runner.compare_results(before, after)
  assert_eq(changes.length(), 1)
  assert_eq(@mb-doctest-runner.count_regressions(changes), 1)
  assert_eq(@mb-doctest-runner.count_fixes(changes), 0)
  assert_eq(@mb-doctest-runner.render_diff_report(changes).contains("regressions: 1"), true)
}

test "差异：检测修复" {
  let good = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let bad = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let before = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([bad]))
  let after = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([good]))
  let changes = @mb-doctest-runner.compare_results(before, after)
  assert_eq(@mb-doctest-runner.count_fixes(changes), 1)
}

test "差异：新增任务" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "let y = 2", @mb-doctest-runner.BlockMode::normal(), "")
  let before = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a]))
  let after = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a, b]))
  let changes = @mb-doctest-runner.compare_results(before, after)
  assert_eq(changes.length(), 1)
  assert_eq(changes[0].before == @mb-doctest-runner.TestStatus::pending(), true)
}
