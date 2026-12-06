import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'components/include_analysis.dart';
import 'components/include_graph.dart';
import 'components/include_graph_view.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({super.key});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  final _analysis = IncludeAnalysis();
  IncludeGraph? _graph;
  String? _directory;
  String? _error;
  bool _busy = false;

  Future<String?> _pickMainFile() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Файли проєкту C++',
          extensions: _analysis.extensions,
        ),
      ],
      initialDirectory: _directory,
    );
    return file == null ? null : File(file.path).parent.path;
  }

  Future<void> _open(Future<String?> Function() select) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final directory = await select();
      if (directory == null || !mounted) return;
      final graph = await _analysis.read(directory);
      if (!mounted) return;
      setState(() {
        _directory = directory;
        _graph = graph;
        _error = null;
      });
    } on FileSystemException catch (error) {
      if (mounted) {
        setState(
          () => _error = 'Не вдалося прочитати проєкт: ${error.message}',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Не вдалося відкрити діалог.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFolder() =>
      _open(() => getDirectoryPath(initialDirectory: _directory));

  @override
  Widget build(BuildContext context) {
    final graph = _graph;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MenuBar(
            children: [
              SubmenuButton(
                menuChildren: [
                  MenuItemButton(
                    onPressed: _busy ? null : _openFolder,
                    child: const Text('Відкрити папку…'),
                  ),
                  MenuItemButton(
                    onPressed: _busy ? null : () => _open(_pickMainFile),
                    child: const Text('Відкрити головний файл…'),
                  ),
                ],
                child: const Text('Файл'),
              ),
            ],
          ),
          if (_error case final error?)
            MaterialBanner(
              backgroundColor: colors.errorContainer,
              content: Text(error),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _error = null),
                  child: const Text('Закрити'),
                ),
              ],
            ),
          Expanded(
            child: switch (graph) {
              null => const SizedBox.shrink(),
              IncludeGraph(files: []) => const Center(
                child: Text('У папці немає файлів .cpp, .h або .rc.'),
              ),
              _ => IncludeGraphView(key: ObjectKey(graph), graph: graph),
            },
          ),
        ],
      ),
    );
  }
}
