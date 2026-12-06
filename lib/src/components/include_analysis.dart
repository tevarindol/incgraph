import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'include_graph.dart';

class IncludeAnalysis {
  List<String> get extensions => const ['cpp', 'h', 'rc'];

  late final _sourceName = RegExp(
    r'\.(' + extensions.join('|') + r')$',
    caseSensitive: false,
  );
  late final _lineSplice = RegExp(r'\\\r?\n');
  late final _lineContent = RegExp(r'[^\r\n]');
  late final _currentDirectoryPrefix = RegExp(r'^(?:\./)+');
  late final _tokens = RegExp(
    r"""//[^\r\n]*|/\*[\s\S]*?(?:\*/|$)|R"([^ ()\\\t\r\n]{0,16})\([\s\S]*?\)\1"|"(?:\\.|[^"\\\r\n])*"|'(?:\\.|[^'\\\r\n])*'""",
  );
  late final _directive = RegExp(
    r'^[ \t]*#[ \t]*include[ \t]*(?:"([^"\r\n]+)"|<([^>\r\n]+)>)',
    multiLine: true,
  );

  Future<IncludeGraph> read(String directory) {
    return Isolate.run(() => _readDirectory(directory));
  }

  Future<IncludeGraph> _readDirectory(String directory) async {
    final paths = await Directory(directory)
        .list(followLinks: false)
        .where((entry) => entry is File && _sourceName.hasMatch(_name(entry)))
        .cast<File>()
        .toList();
    paths.sort((a, b) => _name(a).compareTo(_name(b)));

    final localIndices = <String, int>{
      for (var index = 0; index < paths.length; index++)
        _name(paths[index]): index,
    };
    final externalIndices = <String, int>{};

    int resolveInclude(String target) {
      final name = target
          .replaceAll(r'\', '/')
          .replaceFirst(_currentDirectoryPrefix, '');
      return localIndices[name] ??
          externalIndices.putIfAbsent(
            target,
            () => paths.length + externalIndices.length,
          );
    }

    return IncludeGraph([
      for (final file in paths) await _readFile(file, resolveInclude),
      for (final name in externalIndices.keys)
        IncludeFile(
          name: name,
          preview: 'Поза вибраною папкою',
          external: true,
        ),
    ]);
  }

  Future<IncludeFile> _readFile(
    File file,
    int Function(String) resolveInclude,
  ) async {
    final source = _decode(await file.readAsBytes());
    final preview = <String>[];
    final dependencies = <int>{};

    for (final (target, quoted) in _findIncludes(source)) {
      dependencies.add(resolveInclude(target));
      if (preview.length < 4) {
        preview.add(quoted ? '#include "$target"' : '#include <$target>');
      }
    }
    if (preview.isEmpty) {
      preview.addAll(
        LineSplitter.split(source)
            .where((line) => line.trim().isNotEmpty)
            .take(4),
      );
    }
    return IncludeFile(
      name: _name(file),
      preview: preview.join('\n'),
      dependencies: dependencies,
    );
  }

  Iterable<(String, bool)> _findIncludes(String source) sync* {
    final normalized = source.replaceAll(_lineSplice, '');
    final scan = normalized.replaceAllMapped(_tokens, (match) {
      final token = match[0]!;
      if (token.startsWith('R"')) {
        return token.replaceAll(_lineContent, 'x');
      }
      if (token.startsWith('/')) {
        return token.replaceAll(_lineContent, ' ');
      }
      return token;
    });
    for (final match in _directive.allMatches(scan)) {
      final quoted = match[1];
      yield (quoted ?? match[2]!, quoted != null);
    }
  }

  String _name(FileSystemEntity entry) => entry.uri.pathSegments.last;

  String _decode(List<int> bytes) {
    if (bytes.length >= 2) {
      final littleEndian = bytes[0] == 0xff && bytes[1] == 0xfe;
      final bigEndian = bytes[0] == 0xfe && bytes[1] == 0xff;
      if (littleEndian || bigEndian) {
        return String.fromCharCodes([
          for (var i = 2; i + 1 < bytes.length; i += 2)
            littleEndian
                ? bytes[i] | (bytes[i + 1] << 8)
                : (bytes[i] << 8) | bytes[i + 1],
        ]);
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
  }
}
