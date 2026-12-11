// 文档测试执行器：对代码块做静态验证并生成判定结果。
// MVP 阶段不调用外部编译器，而是验证代码结构、标记与期望输出的一致性。

/// 单个代码块的验证结论。
pub struct VerifyOutcome {
  status : TestStatus
  message : String
}

/// 创建验证结论。
pub fn VerifyOutcome::new(status : TestStatus, message : String) -> VerifyOutcome {
  { status: status, message: message }
}

/// 判断代码是否包含指定子串。
fn code_contains(code : String, needle : String) -> Bool {
  let chars = code.to_array()
  let pat = needle.to_array()
  if pat.length() == 0 {
    return true
  }
  let mut i = 0
  while i + pat.length() <= chars.length() {
    let mut matched = true
    let mut j = 0
    while j < pat.length() {
      if chars[i + j] != pat[j] {
        matched = false
      }
      j += 1
    }
    if matched {
      return true
    }
    i += 1
  }
  false
}

/// 判断代码块是否有可执行内容。
pub fn has_executable_content(code : String) -> Bool {
  code_contains(code, "fn main") ||
  code_contains(code, "assert") ||
  code_contains(code, "println") ||
  code_contains(code, "let ")
}

/// 判断代码块是否声明了预期错误。
pub fn expects_error(code : String) -> Bool {
  code_contains(code, "expect-error") || code_contains(code, "should_fail")
}

/// 判断代码块是否产生输出。
pub fn produces_output(code : String) -> Bool {
  code_contains(code, "println") || code_contains(code, "print")
}

/// 静态验证一个代码块。
pub fn verify_block(block : CodeBlock) -> VerifyOutcome {
  if !block.is_moonbit() {
    return VerifyOutcome::new(Skipped, "not a MoonBit block")
  }
  match block.mode {
    Ignore => VerifyOutcome::new(Skipped, "ignored by marker")
    NoRun => VerifyOutcome::new(Skipped, "compile-only block")
    CompileFail => {
      if expects_error(block.code) {
        VerifyOutcome::new(Passed, "expected failure marker found")
      } else {
        VerifyOutcome::new(Failed, "compile-fail block missing expect-error marker")
      }
    }
    Hidden => {
      if block.code.length() == 0 {
        VerifyOutcome::new(Failed, "hidden block is empty")
      } else {
        VerifyOutcome::new(Passed, "hidden block verified")
      }
    }
    Test => {
      if block.code.length() == 0 {
        VerifyOutcome::new(Failed, "empty code block")
      } else if !has_executable_content(block.code) {
        VerifyOutcome::new(Failed, "no executable statement found")
      } else if block.expectation.length() > 0 && !produces_output(block.code) {
        VerifyOutcome::new(Failed, "expectation declared but no output statement")
      } else {
        VerifyOutcome::new(Passed, "static verification passed")
      }
    }
  }
}

/// 执行单个测试任务。
pub fn run_task(task : DocTest) -> DocTest {
  let outcome = verify_block(task.block)
  task.status = outcome.status
  task.message = outcome.message
  task
}

/// 批量执行测试任务。
pub fn run_all(tasks : Array[DocTest]) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    result.push(run_task(task))
  }
  result
}

/// 生成执行结果报告。
pub fn run_report(tasks : Array[DocTest]) -> String {
  let mut text = task_summary(tasks) + "\n\n"
  for task in tasks {
    text = text + "- " + task.location() + " " + task.status.to_text() + ": " + task.message + "\n"
  }
  text
}

/// 统计通过率（千分比整数）。
pub fn pass_rate(tasks : Array[DocTest]) -> Int {
  if tasks.length() == 0 {
    return 0
  }
  count_by_status(tasks, Passed) * 1000 / tasks.length()
}

/// 查找所有跳过任务的原因。
pub fn skip_reasons(tasks : Array[DocTest]) -> Array[String] {
  let result : Array[String] = []
  for task in tasks {
    if task.status == Skipped {
      result.push(task.message)
    }
  }
  result
}
