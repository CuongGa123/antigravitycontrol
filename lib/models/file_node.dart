class FileNode {
  final String name;
  final String path;
  final bool isDirectory;
  final String? language;
  final int? size;
  final String? modified;
  final int? childCount;

  FileNode({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.language,
    this.size,
    this.modified,
    this.childCount,
  });

  factory FileNode.fromJson(Map<String, dynamic> json) {
    return FileNode(
      name: json['name'] ?? '',
      path: json['path'] ?? '',
      isDirectory: json['isDirectory'] ?? false,
      language: json['language'],
      size: json['size']?.toInt(),
      modified: json['modified'],
      childCount: json['childCount']?.toInt(),
    );
  }

  String get icon {
    if (isDirectory) return '📁';
    switch (language) {
      case 'dart': return '🎯';
      case 'javascript': case 'typescript': return '📜';
      case 'python': return '🐍';
      case 'swift': return '🍎';
      case 'kotlin': case 'java': return '☕';
      case 'html': return '🌐';
      case 'css': case 'scss': return '🎨';
      case 'json': case 'yaml': return '⚙️';
      case 'markdown': return '📝';
      case 'shell': return '💻';
      default: return '📄';
    }
  }

  String get sizeFormatted {
    if (size == null) return '';
    if (size! < 1024) return '${size}B';
    if (size! < 1024 * 1024) return '${(size! / 1024).toStringAsFixed(1)}KB';
    return '${(size! / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}
