// 文档代码块模型与标记解析。

/// 代码块执行模式。
#derive(Eq)
pub enum BlockMode {
  Test
  Ignore
  CompileFail
  Hidden
  NoRun
}

/// 构造普通测试模式。
pub fn BlockMode::normal() -> BlockMode {
  Test
}

/// 构造 ignore 模式。
pub fn BlockMode::ignore() -> BlockMode {
  Ignore
}

/// 构造 compile_fail 模式。
pub fn BlockMode::compile_fail() -> BlockMode {
  CompileFail
}

/// 构造 hidden 模式。
pub fn BlockMode::hidden() -> BlockMode {
  Hidden
}

/// 构造 no_run 模式。
pub fn BlockMode::no_run() -> BlockMode {
  NoRun
}

/// 模式转文本。
pub fn BlockMode::to_text(self : BlockMode) -> String {
  match self {
    Test => "test"
    Ignore => "ignore"
    CompileFail => "compile-fail"
    Hidden => "hidden"
    NoRun => "no-run"
  }
}

/// 判断模式是否需要实际执行。
pub fn BlockMode::runs(self : BlockMode) -> Bool {
  match self {
    Test => true
    Ignore => false
    CompileFail => true
    Hidden => true
    NoRun => false
  }
}

/// 从标记文本解析执行模式。
pub fn parse_mode(marker : String) -> BlockMode {
  if marker == "ignore" {
    Ignore
  } else if marker == "compile_fail" || marker == "compile-fail" {
    CompileFail
  } else if marker == "hidden" {
    Hidden
  } else if marker == "no_run" || marker == "no-run" {
    NoRun
  } else {
    Test
  }
}

/// 一个 Markdown 代码块。
#derive(Eq)
pub struct CodeBlock {
  file : String
  line : Int
  language : String
  code : String
  mode : BlockMode
  expectation : String
}

/// 创建代码块。
pub fn CodeBlock::new(file : String, line : Int, language : String, code : String, mode : BlockMode, expectation : String) -> CodeBlock {
  { file: file, line: line, language: language, code: code, mode: mode, expectation: expectation }
}

/// 判断代码块是否为 MoonBit 语言。
pub fn CodeBlock::is_moonbit(self : CodeBlock) -> Bool {
  self.language == "moonbit" || self.language == "mb"
}

/// 判断代码块是否声明了期望输出标记（即使值为空）。
/// 同时兼容直接构造 CodeBlock 时把期望写入字段的用法。
pub fn CodeBlock::expectation_declared(self : CodeBlock) -> Bool {
  has_expectation_marker(self.code) || self.expectation.length() > 0
}

/// 判断代码是否包含实质性内容（剥离行注释后非空）。
pub fn has_code_content(code : String) -> Bool {
  trim_text(strip_comments(code)).length() > 0
}

/// 判断代码块是否可执行。
pub fn CodeBlock::is_runnable(self : CodeBlock) -> Bool {
  self.is_moonbit() && self.mode.runs() && has_code_content(self.code)
}

/// 代码块行数。
pub fn CodeBlock::line_count(self : CodeBlock) -> Int {
  let chars = self.code.to_array()
  let mut count = 1
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\n' {
      count += 1
    }
    i += 1
  }
  count
}

/// 代码块位置文本。
pub fn CodeBlock::location(self : CodeBlock) -> String {
  self.file + ":" + self.line.to_string()
}

/// 代码块摘要文本。
pub fn CodeBlock::summary(self : CodeBlock) -> String {
  self.location() + " [" + self.language + "][" + self.mode.to_text() + "] " + self.line_count().to_string() + " lines"
}

/// 剥离注释（行注释 `//` 与块注释 `/* */`），但保留字符串与字符字面量中的注释符。
/// 用于判断代码块是否含有真正的可执行语句，避免纯注释块被误判为通过。
pub fn strip_comments(code : String) -> String {
  let chars = code.to_array()
  let n = chars.length()
  let result : Array[Char] = []
  let mut i = 0
  while i < n {
    if chars[i] == '/' && i + 1 < n && chars[i + 1] == '/' {
      while i < n && chars[i] != '\n' {
        i += 1
      }
    } else if chars[i] == '/' && i + 1 < n && chars[i + 1] == '*' {
      i += 2
      while i < n {
        if chars[i] == '*' && i + 1 < n && chars[i + 1] == '/' {
          i += 2
          break
        }
        if chars[i] == '\n' {
          result.push('\n')
        }
        i += 1
      }
    } else if chars[i] == '"' || chars[i] == '\'' {
      let quote = chars[i]
      result.push(quote)
      i += 1
      let mut escaped = false
      while i < n {
        let c = chars[i]
        result.push(c)
        i += 1
        if escaped {
          escaped = false
        } else if c == '\\' {
          escaped = true
        } else if c == quote {
          break
        }
      }
    } else {
      result.push(chars[i])
      i += 1
    }
  }
  String::from_array(result)
}

/// 判断代码是否声明了期望输出标记（即使值为空）。
pub fn has_expectation_marker(code : String) -> Bool {
  let marker = "// doctest: expect="
  let chars = code.to_array()
  let mchars = marker.to_array()
  let mut i = 0
  while i + mchars.length() <= chars.length() {
    let mut matched = true
    let mut j = 0
    while j < mchars.length() {
      if chars[i + j] != mchars[j] {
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

/// 查找代码中的期望输出标记。
pub fn find_expectation(code : String) -> String {
  let marker = "// doctest: expect="
  let chars = code.to_array()
  let mchars = marker.to_array()
  let mut i = 0
  while i + mchars.length() <= chars.length() {
    let mut matched = true
    let mut j = 0
    while j < mchars.length() {
      if chars[i + j] != mchars[j] {
        matched = false
      }
      j += 1
    }
    if matched {
      let mut end = i + mchars.length()
      while end < chars.length() && chars[end] != '\n' {
        end += 1
      }
      return String::from_array(chars[i + mchars.length():end])
    }
    i += 1
  }
  ""
}

/// 查找代码中的标记注释。
pub fn find_mode_marker(code : String) -> String {
  let marker = "// doctest:"
  let chars = code.to_array()
  let mchars = marker.to_array()
  let mut i = 0
  while i + mchars.length() <= chars.length() {
    let mut matched = true
    let mut j = 0
    while j < mchars.length() {
      if chars[i + j] != mchars[j] {
        matched = false
      }
      j += 1
    }
    if matched {
      let start = i + mchars.length()
      let mut end = start
      while end < chars.length() && chars[end] != '\n' {
        end += 1
      }
      let tail = String::from_array(chars[start:end])
      return trim_text(tail)
    }
    i += 1
  }
  ""
}

/// 去掉文本首尾空白。
pub fn trim_text(text : String) -> String {
  let chars = text.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && is_blank(chars[start]) {
    start += 1
  }
  while end > start && is_blank(chars[end - 1]) {
    end -= 1
  }
  String::from_array(chars[start:end])
}

/// 判断字符是否为空白。
fn is_blank(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r' || c == '\n'
}
