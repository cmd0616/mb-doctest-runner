// 文档标记合法性验证：在扫描后检查代码块标记之间的语义冲突。

/// 一条标记问题。
#derive(Eq)
pub struct MarkerIssue {
  block : CodeBlock
  kind : String
  detail : String
}

/// 创建标记问题。
pub fn MarkerIssue::new(block : CodeBlock, kind : String, detail : String) -> MarkerIssue {
  { block: block, kind: kind, detail: detail }
}

/// 标记问题转文本。
pub fn MarkerIssue::to_text(self : MarkerIssue) -> String {
  self.block.location() + " [" + self.kind + "] " + self.detail
}

/// 检查 expect 标记是否为空。
pub fn has_empty_expectation(block : CodeBlock) -> Bool {
  trim_text(block.expectation).length() == 0
}

/// 验证单个代码块的标记一致性。
pub fn validate_block(block : CodeBlock) -> Array[MarkerIssue] {
  let issues : Array[MarkerIssue] = []
  if block.mode == NoRun && block.expectation.length() > 0 {
    issues.push(MarkerIssue::new(block, "no-run-with-expect", "no_run block cannot declare output expectation"))
  }
  if block.mode == CompileFail && block.expectation.length() > 0 {
    issues.push(MarkerIssue::new(block, "compile-fail-with-expect", "compile_fail block should use expect-error instead"))
  }
  if block.mode == Ignore && block.expectation.length() > 0 {
    issues.push(MarkerIssue::new(block, "ignore-with-expect", "ignored block declares unused expectation"))
  }
  if block.is_moonbit() && block.code.length() == 0 {
    issues.push(MarkerIssue::new(block, "empty-code", "MoonBit code block is empty"))
  }
  if block.expectation.length() > 0 && has_empty_expectation(block) {
    issues.push(MarkerIssue::new(block, "blank-expect", "expectation is blank"))
  }
  issues
}

/// 验证全部代码块。
pub fn validate_blocks(blocks : Array[CodeBlock]) -> Array[MarkerIssue] {
  let issues : Array[MarkerIssue] = []
  for block in blocks {
    for issue in validate_block(block) {
      issues.push(issue)
    }
  }
  issues
}

/// 判断代码块是否存在标记问题。
pub fn block_valid(block : CodeBlock) -> Bool {
  validate_block(block).length() == 0
}

/// 渲染标记问题报告。
pub fn render_marker_issues(issues : Array[MarkerIssue]) -> String {
  if issues.length() == 0 {
    return "No marker issues."
  }
  let mut text = "Marker issues: " + issues.length().to_string() + "\n"
  for issue in issues {
    text = text + "- " + issue.to_text() + "\n"
  }
  text
}

/// 统计指定类型的问题数量。
pub fn count_issues_by_kind(issues : Array[MarkerIssue], kind : String) -> Int {
  let mut count = 0
  for issue in issues {
    if issue.kind == kind {
      count += 1
    }
  }
  count
}
