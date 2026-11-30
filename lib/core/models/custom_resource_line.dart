/// 用户自行追加的资源线路。
enum CustomLineKind { remote, local }

class CustomResourceLine {
  const CustomResourceLine({
    required this.id,
    required this.name,
    required this.location,
    required this.kind,
    this.fileName,
    this.snapshotPath,
  });

  static const keyPrefix = 'custom:';

  final String id;
  final String name;

  /// 远程线路为 http(s) 地址；本地线路为 JSON 文件路径。
  final String location;
  final CustomLineKind kind;

  /// 选择本地文件时的原始文件名，用于展示。
  final String? fileName;

  /// 应用目录中的 JSON 副本。原文件不可读时用它兜底。
  final String? snapshotPath;

  String get key => '$keyPrefix$id';

  String get sourceLabel {
    if (kind == CustomLineKind.remote) return location;
    final label = (fileName != null && fileName!.trim().isNotEmpty)
        ? fileName!.trim()
        : location;
    return '本地 · $label';
  }

  CustomResourceLine copyWith({
    String? id,
    String? name,
    String? location,
    CustomLineKind? kind,
    String? fileName,
    String? snapshotPath,
    bool clearFileName = false,
    bool clearSnapshot = false,
  }) {
    return CustomResourceLine(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      kind: kind ?? this.kind,
      fileName: clearFileName ? null : (fileName ?? this.fileName),
      snapshotPath: clearSnapshot ? null : (snapshotPath ?? this.snapshotPath),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'kind': kind.name,
    'fileName': fileName,
    'snapshotPath': snapshotPath,
  };

  factory CustomResourceLine.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind']?.toString();
    return CustomResourceLine(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      kind: kindName == CustomLineKind.local.name
          ? CustomLineKind.local
          : CustomLineKind.remote,
      fileName: json['fileName']?.toString(),
      snapshotPath: json['snapshotPath']?.toString(),
    );
  }
}

/// 线路读取失败时抛出，[toString] 只保留给用户看的说明。
class ResourceLineException implements Exception {
  ResourceLineException(this.message);

  final String message;

  @override
  String toString() => message;
}
