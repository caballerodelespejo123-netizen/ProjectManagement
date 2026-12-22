/// Definition of a custom metadata field belonging to an industry template.
class IndustryFieldDef {
  final String key;
  final String label;
  final String hint;
  final String defaultValue;
  final List<String> options; // Non-empty renders quick suggestion chips / dropdown

  const IndustryFieldDef({
    required this.key,
    required this.label,
    this.hint = '',
    this.defaultValue = '',
    this.options = const [],
  });

  factory IndustryFieldDef.fromJson(Map<String, dynamic> json) {
    return IndustryFieldDef(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      defaultValue: json['defaultValue'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'hint': hint,
        'defaultValue': defaultValue,
        'options': options,
      };

  IndustryFieldDef copyWith({
    String? key,
    String? label,
    String? hint,
    String? defaultValue,
    List<String>? options,
  }) {
    return IndustryFieldDef(
      key: key ?? this.key,
      label: label ?? this.label,
      hint: hint ?? this.hint,
      defaultValue: defaultValue ?? this.defaultValue,
      options: options ?? this.options,
    );
  }
}

/// Template for an initial milestone generated when creating a project.
class MilestoneTemplate {
  final String title;
  final String description;
  final int offsetDays; // Suggested offset from project start date

  const MilestoneTemplate({
    required this.title,
    this.description = '',
    this.offsetDays = 7,
  });

  factory MilestoneTemplate.fromJson(Map<String, dynamic> json) {
    return MilestoneTemplate(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      offsetDays: (json['offsetDays'] as num?)?.toInt() ?? 7,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'offsetDays': offsetDays,
      };
}

/// Reusable industry template defining directory layout, metadata fields,
/// default milestones, and archive verification items.
class IndustryTemplate {
  final String id;
  final String name;
  final String category;
  final String shortCode; // e.g., ENG, RES, GAME
  final String description;
  final String iconKey; // Mapped to minimalist Material Icons in UI
  final int accentColorValue; // Subtle muted dot color (ARGB int)
  final List<String> defaultFolders;
  final List<IndustryFieldDef> fields;
  final List<MilestoneTemplate> defaultMilestones;
  final List<String> archiveChecklist;
  final bool isBuiltIn;

  const IndustryTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.shortCode,
    required this.description,
    required this.iconKey,
    required this.accentColorValue,
    required this.defaultFolders,
    required this.fields,
    required this.defaultMilestones,
    required this.archiveChecklist,
    this.isBuiltIn = true,
  });

  factory IndustryTemplate.fromJson(Map<String, dynamic> json) {
    return IndustryTemplate(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '自定义',
      shortCode: json['shortCode'] as String? ?? 'PRJ',
      description: json['description'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'folder',
      accentColorValue: (json['accentColorValue'] as num?)?.toInt() ?? 0xFF52525B,
      defaultFolders: (json['defaultFolders'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      fields: (json['fields'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(IndustryFieldDef.fromJson)
          .toList(),
      defaultMilestones:
          (json['defaultMilestones'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(MilestoneTemplate.fromJson)
              .toList(),
      archiveChecklist: (json['archiveChecklist'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'shortCode': shortCode,
        'description': description,
        'iconKey': iconKey,
        'accentColorValue': accentColorValue,
        'defaultFolders': defaultFolders,
        'fields': fields.map((f) => f.toJson()).toList(),
        'defaultMilestones': defaultMilestones.map((m) => m.toJson()).toList(),
        'archiveChecklist': archiveChecklist,
        'isBuiltIn': isBuiltIn,
      };

  IndustryTemplate copyWith({
    String? id,
    String? name,
    String? category,
    String? shortCode,
    String? description,
    String? iconKey,
    int? accentColorValue,
    List<String>? defaultFolders,
    List<IndustryFieldDef>? fields,
    List<MilestoneTemplate>? defaultMilestones,
    List<String>? archiveChecklist,
    bool? isBuiltIn,
  }) {
    return IndustryTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      shortCode: shortCode ?? this.shortCode,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      defaultFolders: defaultFolders ?? this.defaultFolders,
      fields: fields ?? this.fields,
      defaultMilestones: defaultMilestones ?? this.defaultMilestones,
      archiveChecklist: archiveChecklist ?? this.archiveChecklist,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    );
  }
}
