// 两次文档测试运行结果的差异比较，用于检测回归。

/// 单个任务的状态变化。
pub struct StatusChange {
  location : String
  before : TestStatus
  after : TestStatus
}

/// 创建状态变化。
pub fn StatusChange::new(location : String, before : TestStatus, after : TestStatus) -> StatusChange {
  { location: location, before: before, after: after }
}

/// 判断变化是否为回归。
pub fn StatusChange::is_regression(self : StatusChange) -> Bool {
  self.before == Passed && self.after == Failed
}

/// 判断变化是否为修复。
pub fn StatusChange::is_fix(self : StatusChange) -> Bool {
  self.before == Failed && self.after == Passed
}

/// 状态变化转文本。
pub fn StatusChange::to_text(self : StatusChange) -> String {
  self.location + ": " + self.before.to_text() + " -> " + self.after.to_text()
}

/// 按位置建立状态索引。
fn status_map(tasks : Array[DocTest]) -> Array[(String, TestStatus)] {
  let result : Array[(String, TestStatus)] = []
  for task in tasks {
    result.push((task.location(), task.status))
  }
  result
}

/// 查找指定位置的状态。
fn find_status(map : Array[(String, TestStatus)], location : String) -> TestStatus? {
  for entry in map {
    if entry.0 == location {
      return Some(entry.1)
    }
  }
  None
}

/// 比较两次运行结果。
pub fn compare_results(before : Array[DocTest], after : Array[DocTest]) -> Array[StatusChange] {
  let changes : Array[StatusChange] = []
  let before_map = status_map(before)
  for task in after {
    match find_status(before_map, task.location()) {
      Some(old_status) => {
        if old_status != task.status {
          changes.push(StatusChange::new(task.location(), old_status, task.status))
        }
      }
      None => changes.push(StatusChange::new(task.location(), Pending, task.status))
    }
  }
  changes
}

/// 统计回归数量。
pub fn count_regressions(changes : Array[StatusChange]) -> Int {
  let mut count = 0
  for change in changes {
    if change.is_regression() {
      count += 1
    }
  }
  count
}

/// 统计修复数量。
pub fn count_fixes(changes : Array[StatusChange]) -> Int {
  let mut count = 0
  for change in changes {
    if change.is_fix() {
      count += 1
    }
  }
  count
}

/// 渲染差异报告。
pub fn render_diff_report(changes : Array[StatusChange]) -> String {
  if changes.length() == 0 {
    return "No status changes."
  }
  let mut text = "Status changes: " + changes.length().to_string() +
    " regressions: " + count_regressions(changes).to_string() +
    " fixes: " + count_fixes(changes).to_string() + "\n"
  for change in changes {
    text = text + "- " + change.to_text() + "\n"
  }
  text
}
