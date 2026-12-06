import 'dart:math' as math;
import 'dart:ui';

import 'package:graphview/GraphView.dart';

import 'include_graph.dart';

class GraphLayout extends Algorithm {
  GraphLayout(IncludeGraph graph) {
    const cardWidth = 240.0;
    const cardHeight = 116.0;
    const columnGap = 48.0;
    const columnStride = cardWidth + columnGap;

    renderer = ArrowEdgeRenderer();
    final ranks = _rankFiles(graph.files);
    final rows = List.generate(ranks.fold(0, math.max) + 1, (_) => <int>[]);
    for (var node = 0; node < ranks.length; node++) {
      rows[ranks[node]].add(node);
    }

    final maxColumns = rows.fold(
      0,
      (width, row) => math.max(width, row.length),
    );
    const rowGap = 84.0;
    const padding = 52.0;
    final contentWidth = maxColumns * cardWidth + (maxColumns - 1) * columnGap;
    cards = List.filled(graph.files.length, Rect.zero);

    for (var rank = 0; rank < rows.length; rank++) {
      final row = rows[rank];
      final left = padding + (maxColumns - row.length) * columnStride / 2;
      final top = padding + (rows.length - rank - 1) * (cardHeight + rowGap);
      for (var column = 0; column < row.length; column++) {
        cards[row[column]] = Rect.fromLTWH(
          left + column * columnStride,
          top,
          cardWidth,
          cardHeight,
        );
      }
    }
    size = Size(
      contentWidth + padding * 2,
      padding * 2 + rows.length * cardHeight + (rows.length - 1) * rowGap,
    );
  }

  late final List<Rect> cards;
  late final Size size;

  @override
  Size run(Graph? graph, double shiftX, double shiftY) {
    for (final node in graph!.nodes) {
      final index = node.key!.value as int;
      node.position = cards[index].topLeft + Offset(shiftX, shiftY);
    }
    return size;
  }

  @override
  void init(Graph? graph) {}

  @override
  void setDimensions(double width, double height) {}

  List<int> _rankFiles(List<IncludeFile> files) {
    final (groupOf, groups) = _groupCycles(files, _finishOrder(files));

    final ranks = List.filled(groups.length, 0);
    for (var group = groups.length - 1; group >= 0; group--) {
      for (final file in groups[group]) {
        for (final dependency in files[file].dependencies) {
          final lowerGroup = groupOf[dependency];
          if (group != lowerGroup) {
            ranks[group] = math.max(ranks[group], ranks[lowerGroup] + 1);
          }
        }
      }
    }
    return [for (final group in groupOf) ranks[group]];
  }

  List<int> _finishOrder(List<IncludeFile> files) {
    final visited = List.filled(files.length, false);
    final finished = <int>[];
    for (var file = 0; file < files.length; file++) {
      if (visited[file]) continue;
      visited[file] = true;
      final stack = [(file, files[file].dependencies.iterator)];
      while (stack.isNotEmpty) {
        final (current, includes) = stack.last;
        if (!includes.moveNext()) {
          finished.add(current);
          stack.removeLast();
          continue;
        }
        final dependency = includes.current;
        if (!visited[dependency]) {
          visited[dependency] = true;
          stack.add((dependency, files[dependency].dependencies.iterator));
        }
      }
    }
    return finished;
  }

  (List<int>, List<List<int>>) _groupCycles(
    List<IncludeFile> files,
    List<int> finished,
  ) {
    final dependents = List.generate(files.length, (_) => <int>[]);
    for (var file = 0; file < files.length; file++) {
      for (final dependency in files[file].dependencies) {
        dependents[dependency].add(file);
      }
    }

    final groupOf = List.filled(files.length, -1);
    final groups = <List<int>>[];
    for (final file in finished.reversed) {
      if (groupOf[file] != -1) continue;
      final group = <int>[];
      final stack = [file];
      groupOf[file] = groups.length;
      while (stack.isNotEmpty) {
        final current = stack.removeLast();
        group.add(current);
        for (final dependent in dependents[current]) {
          if (groupOf[dependent] == -1) {
            groupOf[dependent] = groups.length;
            stack.add(dependent);
          }
        }
      }
      groups.add(group);
    }
    return (groupOf, groups);
  }
}
