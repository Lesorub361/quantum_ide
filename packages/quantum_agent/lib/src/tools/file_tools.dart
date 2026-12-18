/// Built-in file tools: read, write, edit, list, glob, grep, readOutput.
library;

import 'dart:io';

import '../output_store.dart';
import '../tool.dart';
import 'workspace.dart';

const _skipDirs = {
  '.git',
  '.dart_tool',
  'node_modules',
  'build',
  '.gradle',
  '.idea',
  '.pub-cache',
};

Map<String, Object?> _schema(
  Map<String, Object?> props, {
  List<String> required = const [],
}) => {'type': 'object', 'properties': props, 'required': required};

String? _str(Map<String, Object?> a, String k) => a[k]?.toString();

int? _int(Map<String, Object?> a, String k) {
  final v = a[k];
  if (v is int) return v;
  return v == null ? null : int.tryParse(v.toString());
}

ToolOutcome _argError(String name) => ToolOutcome.error(
  'Missing required argument "$name".',
  hint: 'Call the tool again and pass "$name".',
);

/// Recursively lists files, skipping VCS/build directories.
Iterable<File> _walk(Directory dir) sync* {
  List<FileSystemEntity> children;
  try {
    children = dir.listSync(followLinks: false);
  } catch (_) {
    return;
  }
  children.sort((a, b) => a.path.compareTo(b.path));
  for (final e in children) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (e is Directory) {
      if (_skipDirs.contains(name)) continue;
      yield* _walk(e);
    } else if (e is File) {
      yield e;
    }
  }
}

class ReadFileTool extends Tool {
  const ReadFileTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'readFile',
    description:
        'Read a text file (1-based line numbers). Use startLine/endLine to '
        'read a window of large files.',
    parameters: _schema({
      'path': {'type': 'string'},
      'startLine': {'type': 'integer'},
      'endLine': {'type': 'integer'},
    }, required: ['path']),
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final path = _str(args, 'path');
    if (path == null) return _argError('path');
    final String full;
    try {
      full = ws.resolve(path);
    } on WorkspaceException catch (e) {
      return ToolOutcome.error(e.message);
    }
    final f = File(full);
    if (!f.existsSync()) {
      return ToolOutcome.error(
        'File not found: $path',
        hint: 'Use glob or listDir to find the correct path.',
      );
    }
    final String text;
    try {
      text = f.readAsStringSync();
    } catch (_) {
      return ToolOutcome.error('Not a readable text file: $path');
    }
    final lines = text.split('\n');
    final start = (_int(args, 'startLine') ?? 1).clamp(1, lines.length);
    final end = (_int(args, 'endLine') ?? lines.length).clamp(start, lines.length);
    final b = StringBuffer();
    for (var i = start; i <= end; i++) {
      b.writeln('$i: ${lines[i - 1]}');
    }
    final header = (start != 1 || end != lines.length)
        ? '[lines $start-$end of ${lines.length}]\n'
        : '';
    return ToolOutcome.ok('$header$b');
  }
}

class WriteFileTool extends Tool {
  const WriteFileTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'writeFile',
    description: 'Create or overwrite a file with the given content.',
    parameters: _schema({
      'path': {'type': 'string'},
      'content': {'type': 'string'},
    }, required: ['path', 'content']),
  );

  @override
  ToolRisk get risk => ToolRisk.write;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final path = _str(args, 'path');
    final content = _str(args, 'content');
    if (path == null) return _argError('path');
    if (content == null) return _argError('content');
    try {
      final full = ws.resolve(path);
      ws.snapshot(full);
      File(full)
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
      return ToolOutcome.ok('Wrote $path (${content.split('\n').length} lines).');
    } on WorkspaceException catch (e) {
      return ToolOutcome.error(e.message);
    }
  }
}

class EditFileTool extends Tool {
  const EditFileTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'editFile',
    description:
        'Replace an exact snippet in a file. oldString must match exactly '
        'once (include surrounding lines for uniqueness) unless replaceAll '
        'is true.',
    parameters: _schema({
      'path': {'type': 'string'},
      'oldString': {'type': 'string'},
      'newString': {'type': 'string'},
      'replaceAll': {'type': 'boolean'},
    }, required: ['path', 'oldString', 'newString']),
  );

  @override
  ToolRisk get risk => ToolRisk.write;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final path = _str(args, 'path');
    final oldS = _str(args, 'oldString');
    final newS = _str(args, 'newString');
    if (path == null) return _argError('path');
    if (oldS == null || oldS.isEmpty) return _argError('oldString');
    if (newS == null) return _argError('newString');
    final replaceAll = args['replaceAll'] == true;
    try {
      final full = ws.resolve(path);
      final f = File(full);
      if (!f.existsSync()) {
        return ToolOutcome.error(
          'File not found: $path',
          hint: 'Use writeFile to create it, or glob to find the path.',
        );
      }
      final text = f.readAsStringSync();
      final count = oldS.allMatches(text).length;
      if (count == 0) {
        return ToolOutcome.error(
          'oldString was not found in $path.',
          hint: 'Re-read the file with readFile and copy the snippet exactly, '
              'including whitespace and indentation.',
        );
      }
      if (count > 1 && !replaceAll) {
        return ToolOutcome.error(
          'oldString matches $count places in $path.',
          hint: 'Add more surrounding lines to make it unique, or set '
              'replaceAll to true.',
        );
      }
      ws.snapshot(full);
      f.writeAsStringSync(
        replaceAll ? text.replaceAll(oldS, newS) : text.replaceFirst(oldS, newS),
      );
      final removed = oldS.split('\n').length;
      final added = newS.split('\n').length;
      return ToolOutcome.ok(
        'Edited $path: replaced ${replaceAll ? count : 1} occurrence(s) '
        '(-$removed/+$added lines each).',
      );
    } on WorkspaceException catch (e) {
      return ToolOutcome.error(e.message);
    }
  }
}

class ListDirTool extends Tool {
  const ListDirTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'listDir',
    description: 'List the entries of a directory (default: workspace root).',
    parameters: _schema({
      'path': {'type': 'string'},
    }),
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    try {
      final full = ws.resolve(_str(args, 'path') ?? '.');
      final dir = Directory(full);
      if (!dir.existsSync()) {
        return ToolOutcome.error('Directory not found: ${_str(args, 'path')}');
      }
      final entries =
          dir.listSync().map((e) {
            final n = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
            return e is Directory ? '$n/' : n;
          }).toList()..sort();
      return ToolOutcome.ok(entries.isEmpty ? '(empty)' : entries.join('\n'));
    } on WorkspaceException catch (e) {
      return ToolOutcome.error(e.message);
    }
  }
}

RegExp _globToRegex(String glob) {
  final b = StringBuffer('^');
  for (var i = 0; i < glob.length; i++) {
    final c = glob[i];
    if (c == '*') {
      if (i + 1 < glob.length && glob[i + 1] == '*') {
        b.write('.*');
        i++;
        if (i + 1 < glob.length && glob[i + 1] == '/') i++;
      } else {
        b.write('[^/]*');
      }
    } else if (c == '?') {
      b.write('[^/]');
    } else {
      b.write(RegExp.escape(c));
    }
  }
  b.write(r'$');
  return RegExp(b.toString());
}

class GlobTool extends Tool {
  const GlobTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'glob',
    description: 'Find files by glob pattern, e.g. "lib/**/*.dart".',
    parameters: _schema({
      'pattern': {'type': 'string'},
    }, required: ['pattern']),
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final pattern = _str(args, 'pattern');
    if (pattern == null) return _argError('pattern');
    final re = _globToRegex(pattern);
    final hits = <String>[];
    for (final f in _walk(Directory(ws.root))) {
      final rel = ws.relative(f.path);
      if (re.hasMatch(rel)) hits.add(rel);
      if (hits.length >= 300) break;
    }
    return ToolOutcome.ok(hits.isEmpty ? 'No files matched.' : hits.join('\n'));
  }
}

class GrepTool extends Tool {
  const GrepTool(this.ws);
  final Workspace ws;

  @override
  ToolSpec get spec => ToolSpec(
    name: 'grep',
    description:
        'Search file contents with a regular expression. Optional "include" '
        'is a glob filter on file paths.',
    parameters: _schema({
      'pattern': {'type': 'string'},
      'path': {'type': 'string'},
      'include': {'type': 'string'},
    }, required: ['pattern']),
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final pattern = _str(args, 'pattern');
    if (pattern == null) return _argError('pattern');
    final RegExp re;
    try {
      re = RegExp(pattern);
    } catch (e) {
      return ToolOutcome.error('Invalid regular expression: $e');
    }
    final include = _str(args, 'include');
    final includeRe = include == null ? null : _globToRegex(include);
    final Directory base;
    try {
      base = Directory(ws.resolve(_str(args, 'path') ?? '.'));
    } on WorkspaceException catch (e) {
      return ToolOutcome.error(e.message);
    }
    final hits = <String>[];
    outer:
    for (final f in _walk(base)) {
      final rel = ws.relative(f.path);
      if (includeRe != null && !includeRe.hasMatch(rel)) continue;
      final String text;
      try {
        if (f.lengthSync() > 2 * 1024 * 1024) continue;
        text = f.readAsStringSync();
      } catch (_) {
        continue; // binary or unreadable
      }
      final lines = text.split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (re.hasMatch(lines[i])) {
          final line = lines[i].length > 200
              ? '${lines[i].substring(0, 200)}…'
              : lines[i];
          hits.add('$rel:${i + 1}: $line');
          if (hits.length >= 200) {
            hits.add('… (more matches omitted; narrow the pattern or path)');
            break outer;
          }
        }
      }
    }
    return ToolOutcome.ok(hits.isEmpty ? 'No matches.' : hits.join('\n'));
  }
}

/// Pages through output that was too large to show in full.
class ReadOutputTool extends Tool {
  const ReadOutputTool();

  @override
  ToolSpec get spec => ToolSpec(
    name: 'readOutput',
    description:
        'Read a slice of a previously saved large tool output by its id. '
        'offset and limit are CHARACTER counts (NOT line numbers); omit limit '
        'to read 6000 characters per call.',
    parameters: _schema({
      'id': {'type': 'string', 'description': 'Saved output id (e.g. out1).'},
      'offset': {
        'type': 'integer',
        'description': '0-based character offset (default 0).',
      },
      'limit': {
        'type': 'integer',
        'description': 'Max characters to return (default 6000, max 8000).',
      },
    }, required: ['id']),
  );

  @override
  ToolRisk get risk => ToolRisk.read;

  @override
  bool isExploratory(Map<String, Object?> args) => false;

  @override
  Future<ToolOutcome> run(Map<String, Object?> args, ToolContext ctx) async {
    final id = _str(args, 'id');
    if (id == null) return _argError('id');
    final OutputStore? store = ctx.outputStore;
    if (store == null) return const ToolOutcome.error('No output store.');
    final offset = (_int(args, 'offset') ?? 0).clamp(0, 1 << 30);
    final limit = (_int(args, 'limit') ?? 6000).clamp(1, 8000);
    final slice = store.read(id, offset: offset, limit: limit);
    if (slice == null) return ToolOutcome.error('Unknown output id "$id".');
    final total = store.length(id) ?? 0;
    final next = offset + slice.length;
    return ToolOutcome.ok(
      '$slice\n[chars $offset-$next of $total'
      '${next < total ? '; next offset $next' : ''}]',
    );
  }
}
