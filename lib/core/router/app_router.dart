import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/bootstrap_page.dart';
import '../../features/file_explorer/presentation/pages/file_explorer_page.dart';
import '../../features/editor/presentation/pages/editor_page.dart';
import '../../features/preview/presentation/pages/preview_page.dart';
import '../../features/terminal/presentation/pages/terminal_page.dart';
import '../../features/home/presentation/pages/server_page.dart';
import '../../features/home/presentation/pages/package_page.dart';
import '../../features/home/presentation/pages/settings_page.dart';
import '../../features/preview/presentation/widgets/file_preview_widget.dart';
import '../../features/rest_client/presentation/pages/rest_client_page.dart';
import '../../features/github/presentation/pages/github_page.dart';
import '../../shared/widgets/main_layout.dart';
import '../../features/git/presentation/pages/git_graph_page.dart';
import '../../features/home/presentation/pages/database_viewer_page.dart';
import '../../features/home/presentation/pages/devtools_page.dart';
import '../../features/home/presentation/pages/sftp_explorer_page.dart';
import '../../features/workstation/asset_studio_page.dart';
import '../../features/workstation/release_studio_page.dart';
import '../../features/workstation/services_env_hub_page.dart';
import '../../features/pocketstrike/pocketstrike_host_bridge.dart';
import 'package:talker_flutter/talker_flutter.dart';
import '../services/talker_service.dart';
import '../services/network_inspector_service.dart';

class UnfocusRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    FocusManager.instance.primaryFocus?.unfocus();
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    FocusManager.instance.primaryFocus?.unfocus();
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    FocusManager.instance.primaryFocus?.unfocus();
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}

GoRoute _route(String path, Widget page) =>
    GoRoute(path: path, builder: (_, __) => page);

final appRouter = GoRouter(
  initialLocation: '/bootstrap',
  observers: [UnfocusRouteObserver()],
  routes: [
    _route('/bootstrap', const BootstrapPage()),
    // Embedded PocketStrike AI workstation (its own nested navigator).
    GoRoute(
      path: '/pocketstrike',
      builder: (context, state) => ProviderScope(
        overrides: [
          pocketStrikeExitProvider.overrideWithValue(() => context.go('/')),
        ],
        child: const PocketStrikeHost(),
      ),
    ),
    ShellRoute(
      builder: (context, state, child) => MainLayout(child: child),
      routes: [
        _route('/', const HomePage()),
        _route('/explorer', const FileExplorerPage()),
        _route('/editor', const EditorPage()),
        _route('/preview', const PreviewPage()),
        _route('/terminal', const TerminalPage()),
        _route('/servers', const ServerPage()),
        _route('/packages', const PackagePage()),
        _route('/settings', const SettingsPage()),
        GoRoute(
          path: '/preview-file',
          builder: (context, state) {
            final filePath = state.uri.queryParameters['path'] ?? '';
            return FilePreviewWidget(filePath: filePath);
          },
        ),
        _route('/rest-client', const RestClientPage()),
        _route('/github', const GitHubPage()),
        _route('/logs', TalkerScreen(talker: TalkerService.talker)),
        _route('/git-graph', const GitGraphPage()),
        _route('/network-inspector', const NetworkInspectorScreen()),
        _route('/database-viewer', const DatabaseViewerPage()),
        _route('/devtools', const DevToolsPage()),
        _route('/sftp-explorer', const SftpExplorerPage()),
        _route('/release-studio', const ReleaseStudioPage()),
        GoRoute(
          path: '/services-hub',
          builder: (_, state) => ServicesEnvHubPage(
            initialTab: state.uri.queryParameters['tab'],
          ),
        ),
        _route('/asset-studio', const AssetStudioPage()),
      ],
    ),
  ],
);
