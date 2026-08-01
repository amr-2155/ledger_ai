/// A spending category that expenses can be grouped by.
///
/// Categories are fully user editable. The name is free-form while the
/// [iconKey] and [colorValue] drive the visual representation in the UI.
///
/// Instances are immutable.
class Category {
  const Category({
    required this.id,
    required this.name,
    this.iconKey = 'category',
    this.colorValue = 0xFF6750A4,
    this.sortOrder = 0,
    this.isDefault = false,
    required this.createdAt,
  });

  /// Unique identifier.
  final String id;

  /// Display name, e.g. "Food".
  final String name;

  /// Icon registry key, resolved to an `IconData` in the presentation layer.
  final String iconKey;

  /// The ARGB color value used for the category chip and chart slices.
  final int colorValue;

  /// Ordering hint used when displaying category lists.
  final int sortOrder;

  /// Whether this category is a built-in one. Defaults can not be deleted.
  final bool isDefault;

  /// Creation timestamp.
  final DateTime createdAt;

  Category copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    int? sortOrder,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Serializes to a plain JSON compatible map.
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'sortOrder': sortOrder,
        'isDefault': isDefault,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  /// Deserializes from a map produced by [toMap].
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      iconKey: (map['iconKey'] as String?) ?? 'category',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF6750A4,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      isDefault: (map['isDefault'] as bool?) ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          other.id == id &&
          other.name == name &&
          other.iconKey == iconKey &&
          other.colorValue == colorValue;

  @override
  int get hashCode => Object.hash(id, name, iconKey, colorValue);
}
