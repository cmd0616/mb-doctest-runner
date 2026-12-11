// 文档测试任务模型与生成。

/// 测试任务状态。
#derive(Eq)
pub enum TestStatus {
  Pending
  Passed
  Failed
  Skipped
}

/// 构造待执行状态。
pub fn TestStatus::pending() -> TestStatus {
  Pending
}

/// 构造通过状态。
pub fn TestStatus::passed() -> TestStatus {
  Passed
}

/// 构造失败状态。
pub fn TestStatus::failed() -> TestStatus {
  Failed
}

/// 构造跳过状态。
pub fn TestStatus::skipped() -> TestStatus {
  Skipped
}

/// 状态转文本。
pub fn TestStatus::to_text(self : TestStatus) -> String {
  match self {
    Pending => "pending"
    Passed => "passed"
    Failed => "failed"
    Skipped => "skipped"
  }
}

/// 一个文档测试任务。
pub struct DocTest {
  id : Int
  block : CodeBlock
  mut status : TestStatus
  mut message : String
}

/// 创建测试任务。
pub fn DocTest::new(id : Int, block : CodeBlock) -> DocTest {
  { id: id, block: block, status: Pending, message: "" }
}

/// 任务位置。
pub fn DocTest::location(self : DocTest) -> String {
  self.block.location()
}

/// 任务描述。
pub fn DocTest::describe(self : DocTest) -> String {
  "doctest[" + self.id.to_string() + "] " + self.block.summary()
}

/// 从代码块生成测试任务。
pub fn generate_tasks(blocks : Array[CodeBlock]) -> Array[DocTest] {
  let result : Array[DocTest] = []
  let mut id = 1
  for block in blocks {
    result.push(DocTest::new(id, block))
    id += 1
  }
  result
}

/// 只生成可执行的测试任务。
pub fn generate_runnable_tasks(blocks : Array[CodeBlock]) -> Array[DocTest] {
  let runnable : Array[CodeBlock] = []
  for block in blocks {
    if block.is_runnable() {
      runnable.push(block)
    }
  }
  generate_tasks(runnable)
}

/// 统计指定状态的任务数。
pub fn count_by_status(tasks : Array[DocTest], status : TestStatus) -> Int {
  let mut count = 0
  for task in tasks {
    if task.status == status {
      count += 1
    }
  }
  count
}

/// 统计任务总数。
pub fn task_count(tasks : Array[DocTest]) -> Int {
  tasks.length()
}

/// 生成任务摘要文本。
pub fn task_summary(tasks : Array[DocTest]) -> String {
  "Total: " + tasks.length().to_string() +
  " Passed: " + count_by_status(tasks, Passed).to_string() +
  " Failed: " + count_by_status(tasks, Failed).to_string() +
  " Skipped: " + count_by_status(tasks, Skipped).to_string()
}

/// 查找失败任务。
pub fn find_failed(tasks : Array[DocTest]) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if task.status == Failed {
      result.push(task)
    }
  }
  result
}

/// 判断任务是否全部通过。
pub fn all_passed(tasks : Array[DocTest]) -> Bool {
  count_by_status(tasks, Failed) == 0 && count_by_status(tasks, Pending) == 0
}

/// 生成任务清单文本。
pub fn render_task_list(tasks : Array[DocTest]) -> String {
  let mut text = ""
  for task in tasks {
    if text.length() > 0 {
      text = text + "\n"
    }
    text = text + "- " + task.describe() + " => " + task.status.to_text()
  }
  text
}
