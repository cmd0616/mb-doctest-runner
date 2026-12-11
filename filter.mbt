// 任务筛选：按状态、文件与关键词过滤测试任务。

/// 按状态筛选任务。
pub fn filter_by_status(tasks : Array[DocTest], status : TestStatus) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if task.status == status {
      result.push(task)
    }
  }
  result
}

/// 按文件名筛选任务。
pub fn filter_by_file(tasks : Array[DocTest], file : String) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if task.block.file == file {
      result.push(task)
    }
  }
  result
}

/// 按消息关键词筛选任务。
pub fn filter_by_message(tasks : Array[DocTest], keyword : String) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if contains_text(task.message, keyword) {
      result.push(task)
    }
  }
  result
}

/// 按代码块模式筛选任务。
pub fn filter_by_mode(tasks : Array[DocTest], mode : BlockMode) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if task.block.mode == mode {
      result.push(task)
    }
  }
  result
}

/// 只保留失败任务。
pub fn only_failed(tasks : Array[DocTest]) -> Array[DocTest] {
  filter_by_status(tasks, Failed)
}

/// 只保留通过任务。
pub fn only_passed(tasks : Array[DocTest]) -> Array[DocTest] {
  filter_by_status(tasks, Passed)
}

/// 排除指定状态的任务。
pub fn exclude_status(tasks : Array[DocTest], status : TestStatus) -> Array[DocTest] {
  let result : Array[DocTest] = []
  for task in tasks {
    if task.status != status {
      result.push(task)
    }
  }
  result
}

/// 判断文本是否包含子串。
fn contains_text(text : String, needle : String) -> Bool {
  let t = text.to_array()
  let n = needle.to_array()
  if n.length() == 0 {
    return true
  }
  let mut i = 0
  while i + n.length() <= t.length() {
    let mut ok = true
    let mut j = 0
    while j < n.length() {
      if t[i + j] != n[j] {
        ok = false
      }
      j += 1
    }
    if ok {
      return true
    }
    i += 1
  }
  false
}

/// 渲染筛选结果。
pub fn render_filtered(tasks : Array[DocTest]) -> String {
  if tasks.length() == 0 {
    return "No matching doctests."
  }
  render_task_list(tasks)
}
