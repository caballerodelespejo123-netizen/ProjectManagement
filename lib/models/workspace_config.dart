enum AppThemePreference {
  system('system', '跟随系统'),
  light('light', '浅色极简'),
  dark('dark', '深色极简');

  final String key;
  final String label;
  const AppThemePreference(this.key, this.label);

  static AppThemePreference fromKey(String? key) {
    return AppThemePreference.values.firstWhere(
      (e) => e.key == key,
      orElse: () => AppThemePreference.system,
    );
  }
}

/// Reference to a project bound outside the unified workspace directory.
class BoundProjectRef {
  final String projectId;
  final String rootPath;

  const BoundProjectRef({
    required this.projectId,
    required this.rootPath,
  });

  factory BoundProjectRef.fromJson(Map<String, dynamic> json) {
    return BoundProjectRef(
      projectId: json['projectId'] as String? ?? '',
      rootPath: json['rootPath'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'rootPath': rootPath,
      };
}

/// Local device configuration for the Folio workspace and UI preferences.
class WorkspaceConfig {
  final String workspaceRoot;
  final List<BoundProjectRef> boundProjects;
  final AppThemePreference themePreference;
  final bool compactProjectList;
  final bool moveManagedToArchiveFolder;

  const WorkspaceConfig({
    required this.workspaceRoot,
    this.boundProjects = const [],
    this.themePreference = AppThemePreference.system,
    this.compactProjectList = false,
    this.moveManagedToArchiveFolder = true,
  });

  factory WorkspaceConfig.fromJson(
    Map<String, dynamic> json, {
    required String fallbackWorkspaceRoot,
  }) {
    return WorkspaceConfig(
      workspaceRoot: (json['workspaceRoot'] as String?)?.isNotEmpty == true
          ? json['workspaceRoot'] as String
          : fallbackWorkspaceRoot,
      boundProjects: (json['boundProjects'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(BoundProjectRef.fromJson)
          .toList(),
      themePreference:
          AppThemePreference.fromKey(json['themePreference'] as String?),
      compactProjectList: json['compactProjectList'] as bool? ?? false,
      moveManagedToArchiveFolder:
          json['moveManagedToArchiveFolder'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'workspaceRoot': workspaceRoot,
        'boundProjects': boundProjects.map((e) => e.toJson()).toList(),
        'themePreference': themePreference.key,
        'compactProjectList': compactProjectList,
        'moveManagedToArchiveFolder': moveManagedToArchiveFolder,
      };

  WorkspaceConfig copyWith({
    String? workspaceRoot,
    List<BoundProjectRef>? boundProjects,
    AppThemePreference? themePreference,
    bool? compactProjectList,
    bool? moveManagedToArchiveFolder,
  }) {
    return WorkspaceConfig(
      workspaceRoot: workspaceRoot ?? this.workspaceRoot,
      boundProjects: boundProjects ?? this.boundProjects,
      themePreference: themePreference ?? this.themePreference,
      compactProjectList: compactProjectList ?? this.compactProjectList,
      moveManagedToArchiveFolder:
          moveManagedToArchiveFolder ?? this.moveManagedToArchiveFolder,
    );
  }
}
