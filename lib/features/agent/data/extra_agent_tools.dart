import 'package:quantum_ide/features/agent/data/web_agent_tools.dart';
import 'package:quantum_ide/features/agent/domain/agent_tool.dart';

/// Extra agent tools: Web Search and Web Page Fetch.
///
/// NOTE: a former `code_sandbox` tool was removed deliberately — it never
/// executed anything, it just counted lines and reported "0 errors", which
/// could falsely convince the model that broken code was verified. Real
/// code execution belongs to the shell/`verifyProject` tools in the agent
/// runtimes that actually have a Dart/Flutter SDK wired up.
class ExtraAgentTools {
  const ExtraAgentTools._();

  static List<AgentTool> all() => [webSearch(), fetchWebPage()];

  static AgentTool webSearch() => WebAgentTools.webSearch(name: 'web_search');

  static AgentTool fetchWebPage() => WebAgentTools.fetchWebPage();
}
