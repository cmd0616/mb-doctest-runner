// 文档测试报告生成与分组统计。

/// 报告格式标识。
#derive(Eq)
pub enum ReportFormat {
  Text
  Json
  Summary
}

/// 构造文本格式。
pub fn ReportFormat::text() -> ReportFormat {
  Text
}

/// 构造 JSON 格式标识。
pub fn ReportFormat::json() -> ReportFormat {
  Json
}

/// 构造摘要格式。
pub fn ReportFormat::summary() -> ReportFormat {
  Summary
}

/// 格式转文本。
pub fn ReportFormat::to_text(self : ReportFormat) -> String {
  match self {
    Text => "text"
    Json => "json"
    Summary => "summary"
  }
}

/// 单个文件的测试统计。
pub struct FileStats {
  file : String
  total : Int
  passed : Int
  failed : Int
  skipped : Int
}

/// 创建文件统计。
pub fn FileStats::new(file : String) -> FileStats {
  { file: file, total: 0, passed: 0, failed: 0, skipped: 0 }
}

/// 文件统计转文本。
pub fn FileStats::to_text(self : FileStats) -> String {
  self.file + ": " + self.total.to_string() + " tests, " +
  self.passed.to_string() + " passed, " +
  self.failed.to_string() + " failed, " +
  self.skipped.to_string() + " skipped"
}

/// 按文件聚合统计。
pub fn stats_by_file(tasks : Array[DocTest]) -> Array[FileStats] {
  let result : Array[FileStats] = []
  for task in tasks {
    let file = task.block.file
    let mut index = -1
    let mut i = 0
    while i < result.length() {
      if result[i].file == file {
        index = i
      }
      i += 1
    }
    if index < 0 {
      result.push(FileStats::new(file))
      index = result.length() - 1
    }
    let stats = result[index]
    let passed = if task.status == Passed { 1 } else { 0 }
    let failed = if task.status == Failed { 1 } else { 0 }
    let skipped = if task.status == Skipped { 1 } else { 0 }
    result[index] = FileStats::{
      file: stats.file,
      total: stats.total + 1,
      passed: stats.passed + passed,
      failed: stats.failed + failed,
      skipped: stats.skipped + skipped,
    }
  }
  result
}

/// 生成完整文本报告。
pub fn render_text_report(tasks : Array[DocTest]) -> String {
  let mut text = "DocTest Report\n" + task_summary(tasks) + "\n\n"
  let stats = stats_by_file(tasks)
  text = text + "By file:\n"
  for stat in stats {
    text = text + "- " + stat.to_text() + "\n"
  }
  let failed = find_failed(tasks)
  if failed.length() > 0 {
    text = text + "\nFailures:\n"
    for task in failed {
      text = text + "- " + task.location() + ": " + task.message + "\n"
    }
  }
  text
}

/// 生成摘要报告。
pub fn render_summary_report(tasks : Array[DocTest]) -> String {
  let summary = task_summary(tasks)
  let rate = pass_rate(tasks)
  summary + " PassRate: " + rate.to_string() + "/1000"
}

/// 生成 JSON 风格标记报告（MVP 不依赖 JSON 库）。
pub fn render_json_like_report(tasks : Array[DocTest]) -> String {
  let mut text = "{\"total\":" + tasks.length().to_string()
  text = text + ",\"passed\":" + count_by_status(tasks, Passed).to_string()
  text = text + ",\"failed\":" + count_by_status(tasks, Failed).to_string()
  text = text + ",\"skipped\":" + count_by_status(tasks, Skipped).to_string()
  text = text + ",\"results\":["
  let mut first = true
  for task in tasks {
    if !first {
      text = text + ","
    }
    first = false
    text = text + "{\"location\":\"" + task.location() +
      "\",\"status\":\"" + task.status.to_text() +
      "\",\"message\":\"" + task.message + "\"}"
  }
  text + "]}"
}

/// 按格式渲染报告。
pub fn render_report(tasks : Array[DocTest], format : ReportFormat) -> String {
  match format {
    Text => render_text_report(tasks)
    Json => render_json_like_report(tasks)
    Summary => render_summary_report(tasks)
  }
}

/// 判断报告是否表示成功。
pub fn report_success(tasks : Array[DocTest]) -> Bool {
  all_passed(tasks)
}

/// 生成空报告。
pub fn empty_report() -> String {
  "No doctests found."
}
