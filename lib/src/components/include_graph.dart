class IncludeFile {
  const IncludeFile({
    required this.name,
    required this.preview,
    this.external = false,
  });

  final String name;
  final String preview;
  final bool external;
}

typedef IncludeEdge = ({IncludeFile from, IncludeFile to});

class IncludeGraph {
  IncludeGraph({
    required Iterable<IncludeFile> files,
    required Iterable<IncludeEdge> edges,
  }) : files = List.unmodifiable(files),
       edges = List.unmodifiable(edges);

  final List<IncludeFile> files;
  final List<IncludeEdge> edges;
}
