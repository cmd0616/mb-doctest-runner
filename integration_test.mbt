// 报告、配置、CLI 与端到端流程集成测试。

test "报告格式：静态构造与文本" {
  assert_eq(@mb-doctest-runner.ReportFormat::text().to_text(), "text")
  assert_eq(@mb-doctest-runner.ReportFormat::json().to_text(), "json")
  assert_eq(@mb-doctest-runner.ReportFormat::summary().to_text(), "summary")
}

test "报告：空报告" {
  assert_eq(@mb-doctest-runner.empty_report(), "No doctests found.")
}

test "报告：按文件聚合统计" {
  let a = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let b = @mb-doctest-runner.CodeBlock::new("a.md", 2, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let c = @mb-doctest-runner.CodeBlock::new("b.md", 1, "moonbit", "let y = 2", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([a, b, c]))
  let stats = @mb-doctest-runner.stats_by_file(tasks)
  assert_eq(stats.length(), 2)
  assert_eq(stats[0].file, "a.md")
  assert_eq(stats[0].total, 2)
  assert_eq(stats[0].passed, 1)
  assert_eq(stats[0].failed, 1)
  assert_eq(stats[1].file, "b.md")
  assert_eq(stats[1].total, 1)
  assert_eq(stats[0].to_text().contains("a.md:"), true)
}

test "报告：文本报告" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  let text = @mb-doctest-runner.render_text_report(tasks)
  assert_eq(text.contains("DocTest Report"), true)
  assert_eq(text.contains("By file:"), true)
  assert_eq(text.contains("passed"), true)
  assert_eq(@mb-doctest-runner.report_success(tasks), true)
}

test "报告：失败报告包含原因" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  let text = @mb-doctest-runner.render_text_report(tasks)
  assert_eq(text.contains("Failures:"), true)
  assert_eq(text.contains("empty code block"), true)
  assert_eq(@mb-doctest-runner.report_success(tasks), false)
}

test "报告：摘要与 JSON 风格" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::normal(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  let short = @mb-doctest-runner.render_summary_report(tasks)
  assert_eq(short.contains("PassRate: 1000/1000"), true)
  let json = @mb-doctest-runner.render_json_like_report(tasks)
  assert_eq(json.contains("\"total\":1"), true)
  assert_eq(json.contains("\"status\":\"passed\""), true)
  let rendered = @mb-doctest-runner.render_report(tasks, @mb-doctest-runner.ReportFormat::json())
  assert_eq(rendered.contains("\"passed\":1"), true)
}

test "报告：跳过原因" {
  let block = @mb-doctest-runner.CodeBlock::new("a.md", 1, "moonbit", "let x = 1", @mb-doctest-runner.BlockMode::ignore(), "")
  let tasks = @mb-doctest-runner.run_all(@mb-doctest-runner.generate_tasks([block]))
  let reasons = @mb-doctest-runner.skip_reasons(tasks)
  assert_eq(reasons.length(), 1)
  assert_eq(reasons[0].contains("ignored"), true)
}

test "配置：默认值" {
  let config = @mb-doctest-runner.RunConfig::default()
  assert_eq(config.valid(), true)
  assert_eq(config.summary().contains("format=text"), true)
  assert_eq(config.fail_fast, false)
  assert_eq(config.accepts("README.md"), true)
  assert_eq(config.accepts("node_modules/pkg/README.md"), false)
}

test "配置：解析文本" {
  let text = "docs = [\"**/*.md\"]\nskip = [\"vendor/**\"]\nformat = \"json\"\nfail_fast = true\n"
  let config = @mb-doctest-runner.parse_config(text)
  assert_eq(config.valid(), true)
  assert_eq(config.format == @mb-doctest-runner.ReportFormat::json(), true)
  assert_eq(config.fail_fast, true)
  assert_eq(config.skipped_patterns.length(), 1)
}

test "配置：注释与未知键" {
  let text = "# comment\ndocs = [\"*.md\"]\nunknown = 1\n"
  let config = @mb-doctest-runner.parse_config(text)
  assert_eq(config.valid(), false)
  let report = @mb-doctest-runner.render_config_issues(config)
  assert_eq(report.contains("unknown key"), true)
}

test "配置：格式回退" {
  let config = @mb-doctest-runner.parse_config("format = \"weird\"\n")
  assert_eq(config.format == @mb-doctest-runner.ReportFormat::text(), true)
}

test "配置：默认文本可解析" {
  let config = @mb-doctest-runner.parse_config(@mb-doctest-runner.default_config_text())
  assert_eq(config.valid(), true)
  let paths = ["README.md", "docs/guide.md", "_build/generated.md"]
  let selected = config.select(paths)
  assert_eq(selected.length(), 2)
}

test "glob：精确与通配匹配" {
  assert_eq(@mb-doctest-runner.glob_path_match("README.md", "README.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match("*.md", "README.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match("docs/*.md", "docs/guide.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match("docs/*.md", "docs/sub/guide.md"), false)
  assert_eq(@mb-doctest-runner.glob_path_match("docs/**/*.md", "docs/sub/guide.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match("docs/**/*.md", "docs/guide.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match("r?adme.md", "readme.md"), true)
}

test "glob：反斜杠归一化与任一模式" {
  assert_eq(@mb-doctest-runner.glob_path_match("docs\\*.md", "docs/guide.md"), true)
  let patterns = ["README.md", "docs/**"]
  assert_eq(@mb-doctest-runner.glob_path_match_any(patterns, "docs/a/b.md"), true)
  assert_eq(@mb-doctest-runner.glob_path_match_any(patterns, "src/a.md"), false)
}

test "CLI：命令文本" {
  assert_eq(@mb-doctest-runner.CliCommand::check().to_text(), "check")
  assert_eq(@mb-doctest-runner.CliCommand::run().to_text(), "run")
  assert_eq(@mb-doctest-runner.CliCommand::list().to_text(), "list")
  assert_eq(@mb-doctest-runner.CliCommand::help().to_text(), "help")
}

test "CLI：解析 help 与 list" {
  let help = @mb-doctest-runner.parse_cli(["--help"])
  match help {
    Some(req) => assert_eq(req.command == @mb-doctest-runner.CliCommand::help(), true)
    None => assert_eq(1, 0)
  }
  let list = @mb-doctest-runner.parse_cli(["list"])
  match list {
    Some(req) => assert_eq(req.command == @mb-doctest-runner.CliCommand::list(), true)
    None => assert_eq(1, 0)
  }
}

test "CLI：解析 check 与格式选项" {
  let req = @mb-doctest-runner.parse_cli(["check", "README.md", "--format", "summary"])
  match req {
    Some(r) => {
      assert_eq(r.command == @mb-doctest-runner.CliCommand::check(), true)
      assert_eq(r.path, "README.md")
      assert_eq(r.format == @mb-doctest-runner.ReportFormat::summary(), true)
    }
    None => assert_eq(1, 0)
  }
}

test "CLI：解析无效参数" {
  match @mb-doctest-runner.parse_cli(["unknown"]) {
    Some(_) => assert_eq(1, 0)
    None => assert_eq(1, 1)
  }
  match @mb-doctest-runner.parse_cli(["check"]) {
    Some(_) => assert_eq(1, 0)
    None => assert_eq(1, 1)
  }
}

test "CLI：帮助与标记列表文本" {
  assert_eq(@mb-doctest-runner.help_text().contains("Usage"), true)
  assert_eq(@mb-doctest-runner.list_markers_text().contains("compile_fail"), true)
}

test "CLI：请求摘要" {
  let req = @mb-doctest-runner.CliRequest::new(
    @mb-doctest-runner.CliCommand::check(),
    @mb-doctest-runner.ReportFormat::text(),
    "a.md",
  )
  let text = @mb-doctest-runner.request_summary(req)
  assert_eq(text.contains("command=check"), true)
  assert_eq(text.contains("path=a.md"), true)
}

test "端到端：文档检查通过" {
  let text = "# Demo\n\n```moonbit\nlet x = 1\nprintln(x)\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("README.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::summary())
  assert_eq(report.contains("Total: 1"), true)
  assert_eq(report.contains("Passed: 1"), true)
}

test "端到端：文档检查失败定位" {
  let text = "# Demo\n\n```moonbit\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("README.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report.contains("Failed: 1"), true)
  assert_eq(report.contains("README.md:4"), true)
}

test "端到端：空文档" {
  let doc = @mb-doctest-runner.MarkdownDoc::new("empty.md", "no code here")
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report, @mb-doctest-runner.empty_report())
}

test "端到端：CLI 请求执行" {
  let req = @mb-doctest-runner.CliRequest::new(
    @mb-doctest-runner.CliCommand::list(),
    @mb-doctest-runner.ReportFormat::text(),
    "",
  )
  let text = @mb-doctest-runner.execute_request(req)
  assert_eq(text.contains("Supported markers"), true)
}

test "端到端：批量文档检查" {
  let a = @mb-doctest-runner.MarkdownDoc::new("docs/a.md", "```moonbit\nlet x = 1\n```")
  let b = @mb-doctest-runner.MarkdownDoc::new("_build/b.md", "```moonbit\nlet y = 2\n```")
  let config = @mb-doctest-runner.RunConfig::default()
  let report = @mb-doctest-runner.check_documents([a, b], config, @mb-doctest-runner.ReportFormat::summary())
  assert_eq(report.contains("Total: 1"), true)
  assert_eq(report.contains("Passed: 1"), true)
}

test "端到端：批量检查全部跳过" {
  let a = @mb-doctest-runner.MarkdownDoc::new("node_modules/a.md", "```moonbit\nlet x = 1\n```")
  let config = @mb-doctest-runner.RunConfig::default()
  let report = @mb-doctest-runner.check_documents([a], config, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report, @mb-doctest-runner.empty_report())
}

test "端到端：批量摘要" {
  let a = @mb-doctest-runner.MarkdownDoc::new("docs/a.md", "```moonbit\nlet x = 1\n```")
  let b = @mb-doctest-runner.MarkdownDoc::new("README.md", "no code")
  let config = @mb-doctest-runner.RunConfig::default()
  let text = @mb-doctest-runner.batch_summary([a, b], config)
  assert_eq(text.contains("Documents: 2"), true)
  assert_eq(text.contains("Selected: 2"), true)
}

test "缺陷修复：CLI 使用传入正文而非空正文" {
  let req = @mb-doctest-runner.CliRequest::with_content(
    @mb-doctest-runner.CliCommand::check(),
    @mb-doctest-runner.ReportFormat::summary(),
    "loaded.md",
    "# Demo\n\n```moonbit\nlet x = 1\nprintln(x)\n```\n",
  )
  let report = @mb-doctest-runner.execute_check(req)
  assert_eq(report.contains("Total: 1"), true)
  assert_eq(report.contains("Passed: 1"), true)
}

test "缺陷修复：入口执行标记冲突检查" {
  let text = "```moonbit\n// doctest: no_run\nlet x = 1\n// doctest: expect=42\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("conflict.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report.contains("no-run-with-expect"), true)
  assert_eq(report.contains("Failed: 1"), true)
}

test "缺陷修复：入口执行空期望检查" {
  let text = "```moonbit\nlet x = 1\n// doctest: expect=\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("blank.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report.contains("blank-expect"), true)
}

test "缺陷修复：入口拒绝纯注释代码块" {
  let text = "```moonbit\n// let x = 1\n// println(x)\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("comment.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report.contains("comment-only"), true)
  assert_eq(report.contains("Passed: 0"), true)
}

test "缺陷修复：字符串中的 // 不被当作注释剥离" {
  let code = "let url = \"http://example.com\"\nprintln(url)"
  assert_eq(@mb-doctest-runner.has_code_content(code), true)
  assert_eq(@mb-doctest-runner.strip_comments(code).contains("http://example.com"), true)
}

test "缺陷修复：纯块注释被识别为只有注释" {
  let text = "```moonbit\n/* let x = 1 */\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("block-comment.md", text)
  let report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(report.contains("comment-only"), true)
  assert_eq(report.contains("Passed: 0"), true)
}

test "缺陷修复：字符字面量中的引号不破坏注释剥离" {
  let code = "'\"'\n// println(\"boom\")"
  let stripped = @mb-doctest-runner.strip_comments(code)
  assert_eq(stripped.contains("println"), false)
  assert_eq(stripped.contains("'\"'"), true)
}

test "缺陷修复：代码块中多条标记问题只计为一个失败任务" {
  let text = "```moonbit\n// doctest: no_run\nlet x = 1\n// doctest: expect=\n```\n"
  let doc = @mb-doctest-runner.MarkdownDoc::new("multi-issue.md", text)
  let text_report = @mb-doctest-runner.check_document(doc, @mb-doctest-runner.ReportFormat::text())
  assert_eq(text_report.contains("no-run-with-expect"), true)
  assert_eq(text_report.contains("blank-expect"), true)
  assert_eq(text_report.contains("Total: 1"), true)
  assert_eq(text_report.contains("Failed: 1"), true)
}
