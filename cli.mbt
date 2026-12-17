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
  content : String
}

/// 创建请求（无正文，兼容旧 API）。
pub fn CliRequest::new(command : CliCommand, format : ReportFormat, path : String) -> CliRequest {
  CliRequest::with_content(command, format, path, "")
}

/// 创建带文档正文的请求。
/// 本库的 CLI 层不执行文件 IO；宿主负责读取 path 对应内容并通过 content 传入，
/// 避免检查函数拿到空正文而无法检查指定文档。
pub fn CliRequest::with_content(
  command : CliCommand,
  format : ReportFormat,
  path : String,
  content : String,
) -> CliRequest {
  { command: command, format: format, path: path, content: content }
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

/// 生成任务并运行：一个代码块对应一个任务。
/// 标记有问题的块只报告标记问题（多个问题合并到一条消息），其余块执行静态验证。
fn tasks_with_validation(blocks : Array[CodeBlock]) -> Array[DocTest] {
  let tasks : Array[DocTest] = []
  let mut id = 1
  for block in blocks {
    let issues = validate_block(block)
    let task = DocTest::new(id, block)
    if issues.length() > 0 {
      let mut message = ""
      for issue in issues {
        let piece = "[" + issue.kind + "] " + issue.detail
        if message.length() > 0 {
          message = message + "; "
        }
        message = message + piece
      }
      task.status = Failed
      task.message = message
    } else {
      let outcome = verify_block(block)
      task.status = outcome.status
      task.message = outcome.message
    }
    tasks.push(task)
    id += 1
  }
  tasks
}

/// 执行 check 命令：扫描并验证单个文档。
/// 宿主应通过 CliRequest::with_content 传入已加载的文档正文。
pub fn execute_check(req : CliRequest) -> String {
  let doc = MarkdownDoc::new(req.path, req.content)
  let blocks = extract_moonbit_blocks(doc)
  let tasks = tasks_with_validation(blocks)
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
  let tasks = tasks_with_validation(blocks)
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
  let tasks = tasks_with_validation(blocks)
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
