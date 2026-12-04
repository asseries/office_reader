class DocumentFile {
  final String path;
  final String name;
  final String extension;
  final int size;
  final DateTime openedAt;

  const DocumentFile({
    required this.path,
    required this.name,
    required this.extension,
    required this.size,
    required this.openedAt,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'name': name,
        'extension': extension,
        'size': size,
        'openedAt': openedAt.millisecondsSinceEpoch,
      };

  factory DocumentFile.fromJson(Map<String, dynamic> json) => DocumentFile(
        path: json['path'] as String,
        name: json['name'] as String,
        extension: json['extension'] as String,
        size: json['size'] as int,
        openedAt: DateTime.fromMillisecondsSinceEpoch(json['openedAt'] as int),
      );
}
