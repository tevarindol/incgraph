class IncludeFile {
  IncludeFile({
    required this.name,
    required this.preview,
    Iterable<int> dependencies = const [],
    this.external = false,
  }) : dependencies = List.unmodifiable(dependencies);

  final String name;
  final String preview;
  final List<int> dependencies;
  final bool external;
}

class IncludeGraph {
  IncludeGraph(Iterable<IncludeFile> files) : files = List.unmodifiable(files);

  final List<IncludeFile> files;
}
