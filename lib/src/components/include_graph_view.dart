import 'package:flutter/material.dart';
import 'package:graphview/GraphView.dart';

import 'include_file_card.dart';
import 'include_graph.dart';

class IncludeGraphView extends StatefulWidget {
  const IncludeGraphView({super.key, required this.graph});

  final IncludeGraph graph;

  @override
  State<IncludeGraphView> createState() => _IncludeGraphViewState();
}

class _IncludeGraphViewState extends State<IncludeGraphView> {
  final _horizontal = ScrollController();
  final _vertical = ScrollController();
  late SugiyamaAlgorithm _layout;
  late Graph _graph;
  late Map<ValueKey, IncludeFile> _filesByKey;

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
    _layout = SugiyamaAlgorithm(
      SugiyamaConfiguration()
        ..orientation = SugiyamaConfiguration.ORIENTATION_BOTTOM_TOP
        ..nodeSeparation = 48
        ..levelSeparation = 84,
    );
    _graph = Graph();
    final nodes = <IncludeFile, Node>{};
    for (final file in widget.graph.files) {
      nodes[file] = Node.Id(nodes.length);
    }
    _filesByKey = nodes.map((file, node) => MapEntry(node.key!, file));
    _graph.addNodes(nodes.values.toList());

    for (final (:from, :to) in widget.graph.edges) {
      if (from != to) {
        _graph.addEdge(nodes[to]!, nodes[from]!);
      }
    }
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
      return SizedBox(
        width: 240,
        height: 116,
        child: IncludeFileCard(file: _filesByKey[node.key]!),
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
                      height: viewport.maxHeight,
                      child: SingleChildScrollView(
                        controller: _vertical,
                        primary: false,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: viewport.maxWidth,
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: const EdgeInsets.all(52),
                              child: graphView,
                            ),
                          ),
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
