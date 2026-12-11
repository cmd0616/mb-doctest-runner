// 命令行参数解析与执行编排（纯字符串层，不依赖平台 IO）。

/// 命令类型。
#derive(Eq)
pub enum CliCommand {
  Check
  Run
  List
  Help
}

/// 构造 check 命令。
pub fn CliCommand::check() -> CliCommand {
  Check
}

/// 构造 run 命令。
pub fn CliCommand::run() -> CliCommand {
  Run
}

/// 构造 list 命令。
pub fn CliCommand::list() -> CliCommand {
  List
}

/// 构造 help 命令。
pub fn CliCommand::help() -> CliCommand {
  Help
}

/// 命令转文本。
pub fn CliCommand::to_text(self : CliCommand) -> String {
  match self {
    Check => "check"
    Run => "run"
    List => "list"
    Help => "help"
  }
}

/// 命令行请求。
pub struct CliRequest {
  command : CliCommand
  format : ReportFormat
  path : String
}

/// 创建请求。
pub fn CliRequest::new(command : CliCommand, format : ReportFormat, path : String) -> CliRequest {
  { command: command, format: format, path: path }
}

/// 解析命令行参数。
pub fn parse_cli(args : Array[String]) -> CliRequest? {
  if args.length() == 0 {
    return Some(CliRequest::new(Help, Text, ""))
  }
  let command = match args[0] {
    "check" => Check
    "run" => Run
    "list" => List
    "help" => Help
    "-h" => Help
    "--help" => Help
    _ => return None
  }
  if command == Help || command == List {
    return Some(CliRequest::new(command, Text, ""))
  }
  let mut format = Text
  let mut path = ""
  let mut i = 1
  while i < args.length() {
    let arg = args[i]
    if arg == "--format" && i + 1 < args.length() {
      let value = args[i + 1]
      if value == "json" {
        format = Json
      } else if value == "summary" {
        format = Summary
      } else {
        format = Text
      }
      i += 2
    } else if path.length() == 0 {
      path = arg
      i += 1
    } else {
      return None
    }
  }
  if path.length() == 0 {
    return None
  }
  Some(CliRequest::new(command, format, path))
}

/// 帮助文本。
pub fn help_text() -> String {
  "mb-doctest-runner\n\nUsage:\n" +
  "  check <doc.md> [--format text|json|summary]\n" +
  "  run <doc.md> [--format text|json|summary]\n" +
  "  list\n  help\n"
}

/// 支持的标记列表文本。
pub fn list_markers_text() -> String {
  "Supported markers:\n" +
  "- ignore: skip execution\n" +
  "- no_run: compile only\n" +
  "- compile_fail: expect compile failure\n" +
  "- hidden: verify but hide from docs\n" +
  "- expect=<text>: declare expected output\n"
}

/// 执行 check 命令：扫描并验证单个文档。
pub fn execute_check(req : CliRequest) -> String {
  let doc = MarkdownDoc::new(req.path, "")
  let blocks = extract_moonbit_blocks(doc)
  let tasks = run_all(generate_tasks(blocks))
  render_report(tasks, req.format)
}

/// 执行 run 命令：扫描、验证并渲染完整报告。
pub fn execute_run(req : CliRequest) -> String {
  execute_check(req)
}

/// 执行命令行请求。
pub fn execute_request(req : CliRequest) -> String {
  match req.command {
    Help => help_text()
    List => list_markers_text()
    Check => execute_check(req)
    Run => execute_run(req)
  }
}

/// 生成请求摘要。
pub fn request_summary(req : CliRequest) -> String {
  "command=" + req.command.to_text() + " format=" + req.format.to_text() + " path=" + req.path
}

/// 从文档直接执行检查，供库调用者使用。
pub fn check_document(doc : MarkdownDoc, format : ReportFormat) -> String {
  let blocks = extract_moonbit_blocks(doc)
  let tasks = run_all(generate_tasks(blocks))
  if tasks.length() == 0 {
    empty_report()
  } else {
    render_report(tasks, format)
  }
}

/// 按配置批量检查多个文档。
pub fn check_documents(docs : Array[MarkdownDoc], config : RunConfig, format : ReportFormat) -> String {
  let paths : Array[String] = []
  for doc in docs {
    paths.push(doc.path)
  }
  let accepted = config.select(paths)
  let selected : Array[MarkdownDoc] = []
  for doc in docs {
    let mut keep = false
    for path in accepted {
      if doc.path == path {
        keep = true
      }
    }
    if keep {
      selected.push(doc)
    }
  }
  let blocks = extract_from_docs(selected)
  let tasks = run_all(generate_tasks(blocks))
  if tasks.length() == 0 {
    empty_report()
  } else {
    render_report(tasks, format)
  }
}

/// 生成批量检查摘要。
pub fn batch_summary(docs : Array[MarkdownDoc], config : RunConfig) -> String {
  let paths : Array[String] = []
  for doc in docs {
    paths.push(doc.path)
  }
  "Documents: " + docs.length().to_string() +
  " Selected: " + config.select(paths).length().to_string() +
  " " + config.summary()
}
