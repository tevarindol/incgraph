import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:graphview/GraphView.dart';

import 'include_graph.dart';
import 'include_graph_layout.dart';

class IncludeGraphView extends StatefulWidget {
  const IncludeGraphView({super.key, required this.graph});

  final IncludeGraph graph;

  @override
  State<IncludeGraphView> createState() => _IncludeGraphViewState();
}

class _IncludeGraphViewState extends State<IncludeGraphView> {
  final _horizontal = ScrollController();
  final _vertical = ScrollController();
  late GraphLayout _layout;
  late Graph _graph;

  @override
  void initState() {
    super.initState();
    _loadGraph();
  }

  @override
  void didUpdateWidget(IncludeGraphView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.graph != oldWidget.graph) {
      _loadGraph();
    }
  }

  void _loadGraph() {
    _layout = GraphLayout(widget.graph);
    _graph = Graph();
    final files = widget.graph.files;
    final nodes = [
      for (var index = 0; index < files.length; index++) Node.Id(index),
    ];
    _graph.addNodes(nodes);

    _graph.edges.addAll([
      for (var index = 0; index < files.length; index++)
        for (final dependency in files[index].dependencies)
          if (dependency != index) Edge(nodes[dependency], nodes[index]),
    ]);
  }

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget buildCard(Node node) {
      final index = node.key!.value as int;
      return SizedBox.fromSize(
        size: _layout.cards[index].size,
        child: _FileCard(file: widget.graph.files[index]),
      );
    }

    final graphView = GraphView(
      graph: _graph,
      algorithm: _layout,
      animated: false,
      paint: Paint()
        ..color = colors.outline
        ..strokeWidth = 1.5,
      builder: buildCard,
    );
    graphView.delegate = _AllFilesDelegate(
      graph: _graph,
      algorithm: _layout,
      builder: buildCard,
    );
    final scene = SizedBox.fromSize(size: _layout.size, child: graphView);
    return Column(
      children: [
        const Text('Стрілка: #include'),
        Expanded(
          child: LayoutBuilder(
            builder: (context, viewport) => ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: Scrollbar(
                controller: _horizontal,
                thumbVisibility: true,
                notificationPredicate: (event) =>
                    event.metrics.axis == Axis.horizontal,
                child: Scrollbar(
                  controller: _vertical,
                  thumbVisibility: true,
                  notificationPredicate: (event) =>
                      event.metrics.axis == Axis.vertical,
                  child: SingleChildScrollView(
                    controller: _horizontal,
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: math.max(viewport.maxWidth, _layout.size.width),
                      height: viewport.maxHeight,
                      child: SingleChildScrollView(
                        controller: _vertical,
                        primary: false,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: scene,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AllFilesDelegate extends GraphChildDelegate {
  _AllFilesDelegate({
    required super.graph,
    required super.algorithm,
    required super.builder,
  }) : super(controller: null);

  @override
  Graph getVisibleGraphOnly() => graph;
}

class _FileCard extends StatelessWidget {
  const _FileCard({required this.file});

  final IncludeFile file;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (file) {
      IncludeFile(external: true) => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      IncludeFile(name: final name) when name.toLowerCase().endsWith('.h') => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      _ => (colors.surfaceContainerLow, colors.onSurface),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tooltip(
              message: file.name,
              child: Text(
                file.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                file.preview,
                maxLines: 4,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
