// DocTest Runner 配置解析与路径筛选。

/// 运行配置。
pub struct RunConfig {
  mut doc_patterns : Array[String]
  mut skipped_patterns : Array[String]
  mut format : ReportFormat
  mut fail_fast : Bool
  issues : Array[String]
}

/// 创建默认运行配置。
pub fn RunConfig::default() -> RunConfig {
  {
    doc_patterns: ["**/*.md"],
    skipped_patterns: ["node_modules/**", "_build/**"],
    format: Text,
    fail_fast: false,
    issues: [],
  }
}

/// 判断配置是否有效。
pub fn RunConfig::valid(self : RunConfig) -> Bool {
  self.issues.length() == 0
}

/// 判断路径是否应被扫描。
pub fn RunConfig::accepts(self : RunConfig, path : String) -> Bool {
  glob_path_match_any(self.doc_patterns, path) &&
  !glob_path_match_any(self.skipped_patterns, path)
}

/// 按配置筛选文档路径。
pub fn RunConfig::select(self : RunConfig, paths : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for path in paths {
    if self.accepts(path) {
      result.push(path)
    }
  }
  result
}

/// 配置摘要。
pub fn RunConfig::summary(self : RunConfig) -> String {
  "docs=" + self.doc_patterns.length().to_string() +
  " skipped=" + self.skipped_patterns.length().to_string() +
  " format=" + self.format.to_text() +
  " fail_fast=" + self.fail_fast.to_string()
}

/// 按行拆分文本。
fn config_split_lines(text : String) -> Array[String] {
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

/// 查找等号位置。
fn config_find_equal(text : String) -> Int {
  let chars = text.to_array()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '=' {
      return i
    }
    i += 1
  }
  -1
}

/// 解析字符串数组。
fn config_parse_array(value : String) -> Array[String]? {
  let t = trim_text(value)
  let chars = t.to_array()
  if chars.length() < 2 || chars[0] != '[' || chars[chars.length() - 1] != ']' {
    return None
  }
  let inner = String::from_array(chars[1:chars.length() - 1])
  let parts : Array[String] = []
  let mut start = 0
  let mut i = 0
  while i <= inner.length() {
    if i == inner.length() || inner.to_array()[i] == ',' {
      parts.push(String::from_array(inner.to_array()[start:i]))
      start = i + 1
    }
    i += 1
  }
  let result : Array[String] = []
  for part in parts {
    let item = config_unquote(part)
    if item.length() > 0 {
      result.push(item)
    }
  }
  Some(result)
}

/// 去掉引号。
fn config_unquote(value : String) -> String {
  let t = trim_text(value)
  let chars = t.to_array()
  if chars.length() >= 2 && chars[0] == '"' && chars[chars.length() - 1] == '"' {
    String::from_array(chars[1:chars.length() - 1])
  } else {
    t
  }
}

/// 解析配置文本。
pub fn parse_config(text : String) -> RunConfig {
  let config = RunConfig::default()
  let lines = config_split_lines(text)
  for raw in lines {
    let line = trim_text(raw)
    if line.length() == 0 {
      continue
    }
    let chars = line.to_array()
    if chars[0] == '#' {
      continue
    }
    let eq = config_find_equal(line)
    if eq < 0 {
      config.issues.push("missing '=': " + line)
      continue
    }
    let key = trim_text(String::from_array(chars[0:eq]))
    let value = trim_text(String::from_array(chars[eq + 1:chars.length()]))
    match key {
      "docs" => {
        match config_parse_array(value) {
          Some(items) => config.doc_patterns = items
          None => config.issues.push("invalid docs array")
        }
      }
      "skip" => {
        match config_parse_array(value) {
          Some(items) => config.skipped_patterns = items
          None => config.issues.push("invalid skip array")
        }
      }
      "format" => {
        let f = config_unquote(value)
        if f == "json" {
          config.format = Json
        } else if f == "summary" {
          config.format = Summary
        } else {
          config.format = Text
        }
      }
      "fail_fast" => {
        if value == "true" {
          config.fail_fast = true
        } else if value == "false" {
          config.fail_fast = false
        } else {
          config.issues.push("invalid fail_fast value")
        }
      }
      _ => config.issues.push("unknown key: " + key)
    }
  }
  config
}

/// 渲染配置问题。
pub fn render_config_issues(config : RunConfig) -> String {
  let mut text = ""
  for issue in config.issues {
    if text.length() > 0 {
      text = text + "\n"
    }
    text = text + issue
  }
  text
}

/// 生成默认配置文本。
pub fn default_config_text() -> String {
  "docs = [\"**/*.md\"]\n" +
  "skip = [\"node_modules/**\", \"_build/**\"]\n" +
  "format = \"text\"\n" +
  "fail_fast = false\n"
}

/// 简化 glob 匹配：支持 * 与 **。
pub fn glob_path_match(pattern : String, path : String) -> Bool {
  let p = normalize_slashes(pattern).to_array()
  let s = normalize_slashes(path).to_array()
  glob_path_from(p, s, 0, 0)
}

/// 归一化路径分隔符。
fn normalize_slashes(text : String) -> String {
  let chars = text.to_array()
  let mut result = ""
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\\' {
      result = result + "/"
    } else {
      result = result + chars[i].to_string()
    }
    i += 1
  }
  result
}

/// 递归 glob 匹配。
fn glob_path_from(p : Array[Char], s : Array[Char], pi : Int, si : Int) -> Bool {
  if pi == p.length() {
    return si == s.length()
  }
  if p[pi] == '*' {
    let double = pi + 1 < p.length() && p[pi + 1] == '*'
    if double && pi + 2 < p.length() && p[pi + 2] == '/' {
      if glob_path_from(p, s, pi + 3, si) {
        return true
      }
    }
    let step = if double { pi + 2 } else { pi + 1 }
    let mut k = si
    while k <= s.length() {
      if !double && k > si && s[k - 1] == '/' {
        return false
      }
      if glob_path_from(p, s, step, k) {
        return true
      }
      k += 1
    }
    false
  } else if p[pi] == '?' {
    if si < s.length() && s[si] != '/' {
      glob_path_from(p, s, pi + 1, si + 1)
    } else {
      false
    }
  } else {
    if si < s.length() && p[pi] == s[si] {
      glob_path_from(p, s, pi + 1, si + 1)
    } else {
      false
    }
  }
}

/// 匹配任一模式。
pub fn glob_path_match_any(patterns : Array[String], path : String) -> Bool {
  let mut matched = false
  let mut i = 0
  while i < patterns.length() && !matched {
    if glob_path_match(patterns[i], path) {
      matched = true
    }
    i += 1
  }
  matched
}
