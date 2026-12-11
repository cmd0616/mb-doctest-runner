// Markdown 文档扫描与代码块提取。

/// 一个 Markdown 文档。
#derive(Eq)
pub struct MarkdownDoc {
  path : String
  content : String
}

/// 创建 Markdown 文档。
pub fn MarkdownDoc::new(path : String, content : String) -> MarkdownDoc {
  { path: path, content: content }
}

/// 文档行数。
pub fn MarkdownDoc::line_count(self : MarkdownDoc) -> Int {
  split_lines(self.content).length()
}

/// 判断文档是否为空。
pub fn MarkdownDoc::is_empty(self : MarkdownDoc) -> Bool {
  self.content.length() == 0
}

/// 按行拆分文本。
fn split_lines(text : String) -> Array[String] {
  let result : Array[String] = []
  let chars = text.to_array()
  let mut start = 0
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\n' {
      result.push(String::from_array(chars[start:i]))
      start = i + 1
    }
    i += 1
  }
  result.push(String::from_array(chars[start:chars.length()]))
  result
}

/// 判断行是否为代码围栏起始。
pub fn is_fence_start(line : String) -> Bool {
  let t = trim_text(line)
  starts_with_text(t, "```")
}

/// 判断行是否为围栏结束。
pub fn is_fence_end(line : String) -> Bool {
  let t = trim_text(line)
  t == "```" || starts_with_text(t, "~~~")
}

/// 判断字符串是否以前缀开头。
pub fn starts_with_text(text : String, prefix : String) -> Bool {
  let t = text.to_array()
  let p = prefix.to_array()
  if p.length() > t.length() {
    return false
  }
  let mut i = 0
  while i < p.length() {
    if t[i] != p[i] {
      return false
    }
    i += 1
  }
  true
}

/// 拆分围栏信息字符串为语言与标记。
pub fn parse_fence_info(info : String) -> (String, BlockMode) {
  let t = trim_text(info)
  let chars = t.to_array()
  let mut end = 0
  while end < chars.length() && chars[end] != ' ' && chars[end] != '\t' {
    end += 1
  }
  let language = String::from_array(chars[0:end])
  let marker = trim_text(String::from_array(chars[end:chars.length()]))
  if marker.length() == 0 {
    (language, Test)
  } else {
    (language, parse_mode(marker))
  }
}

/// 从围栏行提取信息字符串。
fn fence_info(line : String) -> String {
  let t = trim_text(line)
  let chars = t.to_array()
  let mut i = 0
  while i < chars.length() && chars[i] == '`' {
    i += 1
  }
  String::from_array(chars[i:chars.length()])
}

/// 提取文档中的全部代码块。
pub fn extract_code_blocks(doc : MarkdownDoc) -> Array[CodeBlock] {
  let result : Array[CodeBlock] = []
  let lines = split_lines(doc.content)
  let mut i = 0
  let mut open_line = -1
  let mut language = ""
  let mut declared_mode = Test
  let mut code_lines : Array[String] = []
  while i < lines.length() {
    let line = lines[i]
    if open_line < 0 {
      if is_fence_start(line) {
        let info = parse_fence_info(fence_info(line))
        language = info.0
        declared_mode = info.1
        open_line = i + 2
        code_lines = []
      }
    } else if is_fence_end(line) {
      let code = join_lines(code_lines)
      let inline_marker = find_mode_marker(code)
      let mode = if inline_marker.length() == 0 {
        declared_mode
      } else {
        parse_mode(inline_marker)
      }
      let expectation = find_expectation(code)
      result.push(CodeBlock::new(doc.path, open_line, language, code, mode, expectation))
      open_line = -1
      language = ""
      declared_mode = Test
      code_lines = []
    } else {
      code_lines.push(line)
    }
    i += 1
  }
  result
}

/// 合并代码行。
fn join_lines(lines : Array[String]) -> String {
  let mut result = ""
  let mut i = 0
  while i < lines.length() {
    if i > 0 {
      result = result + "\n"
    }
    result = result + lines[i]
    i += 1
  }
  result
}

/// 统计文档中的围栏数量。
pub fn count_fences(doc : MarkdownDoc) -> Int {
  let lines = split_lines(doc.content)
  let mut count = 0
  for line in lines {
    if is_fence_start(line) || is_fence_end(line) {
      count += 1
    }
  }
  count
}

/// 只提取 MoonBit 代码块。
pub fn extract_moonbit_blocks(doc : MarkdownDoc) -> Array[CodeBlock] {
  let result : Array[CodeBlock] = []
  for block in extract_code_blocks(doc) {
    if block.is_moonbit() {
      result.push(block)
    }
  }
  result
}

/// 统计可执行的 MoonBit 代码块。
pub fn count_runnable_blocks(doc : MarkdownDoc) -> Int {
  let mut count = 0
  for block in extract_moonbit_blocks(doc) {
    if block.is_runnable() {
      count += 1
    }
  }
  count
}

/// 提取全部文档中的 MoonBit 代码块。
pub fn extract_from_docs(docs : Array[MarkdownDoc]) -> Array[CodeBlock] {
  let result : Array[CodeBlock] = []
  for doc in docs {
    for block in extract_moonbit_blocks(doc) {
      result.push(block)
    }
  }
  result
}
