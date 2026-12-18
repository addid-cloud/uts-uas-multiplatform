class Note {
  static const categories = ['Pribadi', 'Kuliah', 'Kerja', 'Ide'];
  final int? id;
  final String title;
  final String content;
  final DateTime createdAt;
  final String category;
  final int colorIndex;
  final bool isPinned;
  final String? imagePath;
  final double? latitude;
  final double? longitude;
  final String? locationLabel;

  Note({
    this.id,
    required this.title,
    required this.content,
    DateTime? createdAt,
    this.category = 'Pribadi',
    this.colorIndex = 0,
    this.isPinned = false,
    this.imagePath,
    this.latitude,
    this.longitude,
    this.locationLabel,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get hasImage => imagePath != null && imagePath!.trim().isNotEmpty;

  bool get hasLocation => latitude != null && longitude != null;

  String get formattedCoordinates => hasLocation
      ? '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}'
      : '';

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'content': content,
    'created_at': createdAt.toIso8601String(),
    'category': category,
    'color_index': colorIndex,
    'is_pinned': isPinned ? 1 : 0,
    'image_path': imagePath,
    'latitude': latitude,
    'longitude': longitude,
    'location_label': locationLabel,
  };

  factory Note.fromMap(Map<String, Object?> m) => Note(
    id: m['id'] as int?,
    title: m['title'] as String,
    content: m['content'] as String,
    createdAt: DateTime.parse(m['created_at'] as String),
    category: m['category'] as String? ?? 'Pribadi',
    colorIndex: m['color_index'] as int? ?? 0,
    isPinned: m['is_pinned'] == 1,
    imagePath: m['image_path'] as String?,
    latitude: (m['latitude'] as num?)?.toDouble(),
    longitude: (m['longitude'] as num?)?.toDouble(),
    locationLabel: m['location_label'] as String?,
  );

  Note copyWith({
    bool? isPinned,
    String? imagePath,
    bool clearImage = false,
    double? latitude,
    double? longitude,
    String? locationLabel,
    bool clearLocation = false,
  }) => Note(
    id: id,
    title: title,
    content: content,
    createdAt: createdAt,
    category: category,
    colorIndex: colorIndex,
    isPinned: isPinned ?? this.isPinned,
    imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    latitude: clearLocation ? null : (latitude ?? this.latitude),
    longitude: clearLocation ? null : (longitude ?? this.longitude),
    locationLabel: clearLocation
        ? null
        : (locationLabel ?? this.locationLabel),
  );
}
