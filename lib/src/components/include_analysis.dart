import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:charset/charset.dart' show hasUtf16Bom, utf16;

import 'include_graph.dart';

const _lineComment = r'//[^\r\n]*';
const _blockComment = r'/\*[\s\S]*?(?:\*/|$)';
const _rawString = r'R"([^ ()\\\t\r\n]{0,16})\([\s\S]*?\)\1"';
const _quotedString = r'"(?:\\.|[^"\\\r\n])*"';
const _characterLiteral = r"'(?:\\.|[^'\\\r\n])*'";

final _lineSplice = RegExp(r'\\\r?\n');
final _lineContent = RegExp(r'[^\r\n]');
final _tokens = RegExp(
  '$_lineComment|$_blockComment|$_rawString|$_quotedString|$_characterLiteral',
);
final _directive = RegExp(
  r'^[ \t]*#[ \t]*include[ \t]*(?:"([^"\r\n]+)"|<([^>\r\n]+)>)',
  multiLine: true,
);

class IncludeAnalysis {
  List<String> get extensions => const ['cpp', 'h', 'rc'];

  Future<IncludeGraph> read(String directory) {
    return Isolate.run(() => _readDirectory(directory));
  }

  Future<IncludeGraph> _readDirectory(String directory) async {
    final paths = await Directory(directory)
        .list(followLinks: false)
        .where((entry) => entry is File && _isSourceFile(entry))
        .cast<File>()
        .toList();
    paths.sort((a, b) => _name(a).compareTo(_name(b)));

    final sources = [for (final path in paths) await _readFile(path)];
    final localFiles = {
      for (final source in sources) source.file.name: source.file,
    };
    final externalFiles = <String, IncludeFile>{};

    IncludeFile resolveInclude(String target) {
      var name = target.replaceAll(r'\', '/');
      while (name.startsWith('./')) {
        name = name.substring(2);
      }
      return localFiles[name] ??
          externalFiles.putIfAbsent(
            target,
            () => IncludeFile(
              name: target,
              preview: 'Поза вибраною папкою',
              external: true,
            ),
          );
    }

    final edges = {
      for (final (:file, :targets) in sources)
        for (final target in targets) (from: file, to: resolveInclude(target)),
    };
    return IncludeGraph(
      files: [
        for (final source in sources) source.file,
        ...externalFiles.values,
      ],
      edges: edges,
    );
  }

  Future<({IncludeFile file, Set<String> targets})> _readFile(File file) async {
    final source = _decode(await file.readAsBytes());
    final preview = <String>[];
    final targets = <String>{};

    for (final (target, quoted) in _findIncludes(source)) {
      targets.add(target);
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
    return (
      file: IncludeFile(name: _name(file), preview: preview.join('\n')),
      targets: targets,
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

  bool _isSourceFile(File file) {
    final name = _name(file).toLowerCase();
    return extensions.any((extension) => name.endsWith('.$extension'));
  }

  String _name(FileSystemEntity entry) => entry.uri.pathSegments.last;

  String _decode(List<int> bytes) => hasUtf16Bom(bytes)
      ? utf16.decode(bytes)
      : utf8.decode(bytes, allowMalformed: true);
}
