/// Lifecycle status of a project.
enum ProjectStatus {
  planning('planning', '规划中'),
  active('active', '进行中'),
  onHold('onHold', '暂停'),
  completed('completed', '待归档'),
  archived('archived', '已归档');

  final String key;
  final String label;
  const ProjectStatus(this.key, this.label);

  static ProjectStatus fromKey(String? key) {
    return ProjectStatus.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ProjectStatus.active,
    );
  }
}

/// How the project's root directory is connected to disk.
enum StorageMode {
  /// Managed under the unified Workspace root (`<Workspace>/<Industry>/<Code>_<Name>`).
  managed('managed', '统一工作区'),

  /// Bound to an existing local folder without moving its files.
  bound('bound', '绑定已有目录');

  final String key;
  final String label;
  const StorageMode(this.key, this.label);

  static StorageMode fromKey(String? key) {
    return StorageMode.values.firstWhere(
      (e) => e.key == key,
      orElse: () => StorageMode.managed,
    );
  }
}

enum MilestoneStatus {
  pending('pending', '未开始'),
  inProgress('inProgress', '进行中'),
  done('done', '已完成'),
  delayed('delayed', '延期');

  final String key;
  final String label;
  const MilestoneStatus(this.key, this.label);

  static MilestoneStatus fromKey(String? key) {
    return MilestoneStatus.values.firstWhere(
      (e) => e.key == key,
      orElse: () => MilestoneStatus.pending,
    );
  }
}

enum TaskPriority {
  low('low', '低'),
  normal('normal', '中'),
  high('high', '高');

  final String key;
  final String label;
  const TaskPriority(this.key, this.label);

  static TaskPriority fromKey(String? key) {
    return TaskPriority.values.firstWhere(
      (e) => e.key == key,
      orElse: () => TaskPriority.normal,
    );
  }
}

class ProjectTask {
  final String id;
  final String title;
  final bool completed;
  final DateTime? dueDate;
  final TaskPriority priority;
  final String note;

  const ProjectTask({
    required this.id,
    required this.title,
    this.completed = false,
    this.dueDate,
    this.priority = TaskPriority.normal,
    this.note = '',
  });

  factory ProjectTask.fromJson(Map<String, dynamic> json) {
    return ProjectTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
      dueDate: _parseDate(json['dueDate']),
      priority: TaskPriority.fromKey(json['priority'] as String?),
      note: json['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'completed': completed,
        'dueDate': dueDate?.toIso8601String(),
        'priority': priority.key,
        'note': note,
      };

  ProjectTask copyWith({
    String? id,
    String? title,
    bool? completed,
    DateTime? dueDate,
    bool clearDueDate = false,
    TaskPriority? priority,
    String? note,
  }) {
    return ProjectTask(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      priority: priority ?? this.priority,
      note: note ?? this.note,
    );
  }
}

class Milestone {
  final String id;
  final String title;
  final String description;
  final DateTime? startDate;
  final DateTime? dueDate;
  final MilestoneStatus status;
  final List<ProjectTask> tasks;
  final String deliverableNote;

  const Milestone({
    required this.id,
    required this.title,
    this.description = '',
    this.startDate,
    this.dueDate,
    this.status = MilestoneStatus.pending,
    this.tasks = const [],
    this.deliverableNote = '',
  });

  double get progress {
    if (status == MilestoneStatus.done) return 1.0;
    if (tasks.isEmpty) {
      return status == MilestoneStatus.inProgress ? 0.5 : 0.0;
    }
    final doneCount = tasks.where((t) => t.completed).length;
    return doneCount / tasks.length;
  }

  bool get isOverdue {
    if (status == MilestoneStatus.done || dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(today);
  }

  factory Milestone.fromJson(Map<String, dynamic> json) {
    return Milestone(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      startDate: _parseDate(json['startDate']),
      dueDate: _parseDate(json['dueDate']),
      status: MilestoneStatus.fromKey(json['status'] as String?),
      tasks: (json['tasks'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ProjectTask.fromJson)
          .toList(),
      deliverableNote: json['deliverableNote'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'startDate': startDate?.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'status': status.key,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'deliverableNote': deliverableNote,
      };

  Milestone copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    MilestoneStatus? status,
    List<ProjectTask>? tasks,
    String? deliverableNote,
  }) {
    return Milestone(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      deliverableNote: deliverableNote ?? this.deliverableNote,
    );
  }
}

class DeliverableItem {
  final String id;
  final String title;
  final String folderHint;
  final bool completed;

  const DeliverableItem({
    required this.id,
    required this.title,
    this.folderHint = '',
    this.completed = false,
  });

  factory DeliverableItem.fromJson(Map<String, dynamic> json) {
    return DeliverableItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      folderHint: json['folderHint'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'folderHint': folderHint,
        'completed': completed,
      };

  DeliverableItem copyWith({
    String? id,
    String? title,
    String? folderHint,
    bool? completed,
  }) {
    return DeliverableItem(
      id: id ?? this.id,
      title: title ?? this.title,
      folderHint: folderHint ?? this.folderHint,
      completed: completed ?? this.completed,
    );
  }
}

class ProjectMember {
  final String id;
  final String name;
  final String role;
  final String contact;

  const ProjectMember({
    required this.id,
    required this.name,
    required this.role,
    this.contact = '',
  });

  factory ProjectMember.fromJson(Map<String, dynamic> json) {
    return ProjectMember(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      role: json['role'] as String? ?? '',
      contact: json['contact'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'contact': contact,
      };
}

class ProjectLogEntry {
  final String id;
  final DateTime createdAt;
  final String content;
  final String category; // e.g., 规划, 进展, 变更, 归档

  const ProjectLogEntry({
    required this.id,
    required this.createdAt,
    required this.content,
    this.category = '进展',
  });

  factory ProjectLogEntry.fromJson(Map<String, dynamic> json) {
    return ProjectLogEntry(
      id: json['id'] as String? ?? '',
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      content: json['content'] as String? ?? '',
      category: json['category'] as String? ?? '进展',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'content': content,
        'category': category,
      };
}

/// Optional metadata overlay attached to any file path (relative to project root).
class FileMetadata {
  final String relativePath; // Always POSIX `/` normalized for cross-platform sync
  final String version; // e.g. v1.0, Rev.B
  final List<String> tags; // e.g. 定稿, 初稿, 核心交付
  final String note;
  final bool pinned;

  const FileMetadata({
    required this.relativePath,
    this.version = '',
    this.tags = const [],
    this.note = '',
    this.pinned = false,
  });

  bool get isEmpty =>
      version.trim().isEmpty &&
      tags.isEmpty &&
      note.trim().isEmpty &&
      !pinned;

  factory FileMetadata.fromJson(Map<String, dynamic> json) {
    return FileMetadata(
      relativePath: json['relativePath'] as String? ?? '',
      version: json['version'] as String? ?? '',
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      note: json['note'] as String? ?? '',
      pinned: json['pinned'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'relativePath': relativePath,
        'version': version,
        'tags': tags,
        'note': note,
        'pinned': pinned,
      };

  FileMetadata copyWith({
    String? relativePath,
    String? version,
    List<String>? tags,
    String? note,
    bool? pinned,
  }) {
    return FileMetadata(
      relativePath: relativePath ?? this.relativePath,
      version: version ?? this.version,
      tags: tags ?? this.tags,
      note: note ?? this.note,
      pinned: pinned ?? this.pinned,
    );
  }
}

class ArchiveCheckItem {
  final String id;
  final String label;
  final bool checked;

  const ArchiveCheckItem({
    required this.id,
    required this.label,
    this.checked = false,
  });

  factory ArchiveCheckItem.fromJson(Map<String, dynamic> json) {
    return ArchiveCheckItem(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
      checked: json['checked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'checked': checked,
      };

  ArchiveCheckItem copyWith({
    String? id,
    String? label,
    bool? checked,
  }) {
    return ArchiveCheckItem(
      id: id ?? this.id,
      label: label ?? this.label,
      checked: checked ?? this.checked,
    );
  }
}

class ArchiveInfo {
  final DateTime? archivedAt;
  final String archiveCode;
  final String summaryNote;
  final String lastZipExportPath;
  final int archivedFileCount;
  final int archivedTotalBytes;
  final List<ArchiveCheckItem> checklist;
  final bool locked;

  const ArchiveInfo({
    this.archivedAt,
    this.archiveCode = '',
    this.summaryNote = '',
    this.lastZipExportPath = '',
    this.archivedFileCount = 0,
    this.archivedTotalBytes = 0,
    this.checklist = const [],
    this.locked = false,
  });

  factory ArchiveInfo.fromJson(Map<String, dynamic> json) {
    return ArchiveInfo(
      archivedAt: _parseDate(json['archivedAt']),
      archiveCode: json['archiveCode'] as String? ?? '',
      summaryNote: json['summaryNote'] as String? ?? '',
      lastZipExportPath: json['lastZipExportPath'] as String? ?? '',
      archivedFileCount: (json['archivedFileCount'] as num?)?.toInt() ?? 0,
      archivedTotalBytes: (json['archivedTotalBytes'] as num?)?.toInt() ?? 0,
      checklist: (json['checklist'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ArchiveCheckItem.fromJson)
          .toList(),
      locked: json['locked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'archivedAt': archivedAt?.toIso8601String(),
        'archiveCode': archiveCode,
        'summaryNote': summaryNote,
        'lastZipExportPath': lastZipExportPath,
        'archivedFileCount': archivedFileCount,
        'archivedTotalBytes': archivedTotalBytes,
        'checklist': checklist.map((c) => c.toJson()).toList(),
        'locked': locked,
      };

  ArchiveInfo copyWith({
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    String? archiveCode,
    String? summaryNote,
    String? lastZipExportPath,
    int? archivedFileCount,
    int? archivedTotalBytes,
    List<ArchiveCheckItem>? checklist,
    bool? locked,
  }) {
    return ArchiveInfo(
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      archiveCode: archiveCode ?? this.archiveCode,
      summaryNote: summaryNote ?? this.summaryNote,
      lastZipExportPath: lastZipExportPath ?? this.lastZipExportPath,
      archivedFileCount: archivedFileCount ?? this.archivedFileCount,
      archivedTotalBytes: archivedTotalBytes ?? this.archivedTotalBytes,
      checklist: checklist ?? this.checklist,
      locked: locked ?? this.locked,
    );
  }
}

/// Core Project aggregate persisted inside `<rootPath>/.folio/project.json`.
class Project {
  static const int currentSchemaVersion = 1;

  final String id;
  final String code;
  final String name;
  final String industryId;
  final String industryName;
  final ProjectStatus status;
  final StorageMode storageMode;
  final String rootPath; // Runtime resolved path on current device
  final String summary;
  final String goals;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? startDate;
  final DateTime? targetDate;
  final List<String> tags;
  final Map<String, String> customFields;
  final List<Milestone> milestones;
  final List<DeliverableItem> deliverables;
  final List<ProjectMember> members;
  final List<ProjectLogEntry> logs;
  final Map<String, FileMetadata> fileMetadata; // Keyed by POSIX relative path
  final ArchiveInfo archiveInfo;
  final bool starred;

  const Project({
    required this.id,
    required this.code,
    required this.name,
    required this.industryId,
    required this.industryName,
    required this.status,
    required this.storageMode,
    required this.rootPath,
    this.summary = '',
    this.goals = '',
    required this.createdAt,
    required this.updatedAt,
    this.startDate,
    this.targetDate,
    this.tags = const [],
    this.customFields = const {},
    this.milestones = const [],
    this.deliverables = const [],
    this.members = const [],
    this.logs = const [],
    this.fileMetadata = const {},
    this.archiveInfo = const ArchiveInfo(),
    this.starred = false,
  });

  bool get isArchived => status == ProjectStatus.archived;
  bool get isReadOnly => isArchived && archiveInfo.locked;

  double get progress {
    if (isArchived || status == ProjectStatus.completed) return 1.0;
    if (milestones.isEmpty) {
      if (deliverables.isEmpty) return 0.0;
      return deliverables.where((d) => d.completed).length / deliverables.length;
    }
    final sum = milestones.fold<double>(0.0, (acc, m) => acc + m.progress);
    return sum / milestones.length;
  }

  Milestone? get nextMilestone {
    final active = milestones
        .where((m) => m.status != MilestoneStatus.done)
        .toList();
    if (active.isEmpty) return null;
    active.sort((a, b) {
      if (a.dueDate == null && b.dueDate == null) return 0;
      if (a.dueDate == null) return 1;
      if (b.dueDate == null) return -1;
      return a.dueDate!.compareTo(b.dueDate!);
    });
    return active.first;
  }

  int get overdueMilestoneCount =>
      milestones.where((m) => m.isOverdue).length;

  factory Project.fromJson(
    Map<String, dynamic> json, {
    String? resolvedRootPath,
  }) {
    final rawMeta = json['fileMetadata'] as Map<String, dynamic>? ?? const {};
    final parsedMeta = <String, FileMetadata>{};
    rawMeta.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedMeta[key] = FileMetadata.fromJson(value);
      }
    });

    final rawFields = json['customFields'] as Map<String, dynamic>? ?? const {};
    final parsedFields = <String, String>{};
    rawFields.forEach((key, value) {
      parsedFields[key] = value?.toString() ?? '';
    });

    return Project(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '未命名项目',
      industryId: json['industryId'] as String? ?? 'general',
      industryName: json['industryName'] as String? ?? '通用项目',
      status: ProjectStatus.fromKey(json['status'] as String?),
      storageMode: StorageMode.fromKey(json['storageMode'] as String?),
      rootPath: resolvedRootPath ?? (json['rootPath'] as String? ?? ''),
      summary: json['summary'] as String? ?? '',
      goals: json['goals'] as String? ?? '',
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
      startDate: _parseDate(json['startDate']),
      targetDate: _parseDate(json['targetDate']),
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      customFields: parsedFields,
      milestones: (json['milestones'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Milestone.fromJson)
          .toList(),
      deliverables: (json['deliverables'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DeliverableItem.fromJson)
          .toList(),
      members: (json['members'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ProjectMember.fromJson)
          .toList(),
      logs: (json['logs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ProjectLogEntry.fromJson)
          .toList(),
      fileMetadata: parsedMeta,
      archiveInfo: json['archiveInfo'] is Map<String, dynamic>
          ? ArchiveInfo.fromJson(json['archiveInfo'] as Map<String, dynamic>)
          : const ArchiveInfo(),
      starred: json['starred'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': currentSchemaVersion,
        'id': id,
        'code': code,
        'name': name,
        'industryId': industryId,
        'industryName': industryName,
        'status': status.key,
        'storageMode': storageMode.key,
        'rootPath': rootPath,
        'summary': summary,
        'goals': goals,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'startDate': startDate?.toIso8601String(),
        'targetDate': targetDate?.toIso8601String(),
        'tags': tags,
        'customFields': customFields,
        'milestones': milestones.map((m) => m.toJson()).toList(),
        'deliverables': deliverables.map((d) => d.toJson()).toList(),
        'members': members.map((m) => m.toJson()).toList(),
        'logs': logs.map((l) => l.toJson()).toList(),
        'fileMetadata': fileMetadata.map((k, v) => MapEntry(k, v.toJson())),
        'archiveInfo': archiveInfo.toJson(),
        'starred': starred,
      };

  Project copyWith({
    String? id,
    String? code,
    String? name,
    String? industryId,
    String? industryName,
    ProjectStatus? status,
    StorageMode? storageMode,
    String? rootPath,
    String? summary,
    String? goals,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? targetDate,
    bool clearTargetDate = false,
    List<String>? tags,
    Map<String, String>? customFields,
    List<Milestone>? milestones,
    List<DeliverableItem>? deliverables,
    List<ProjectMember>? members,
    List<ProjectLogEntry>? logs,
    Map<String, FileMetadata>? fileMetadata,
    ArchiveInfo? archiveInfo,
    bool? starred,
  }) {
    return Project(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      industryId: industryId ?? this.industryId,
      industryName: industryName ?? this.industryName,
      status: status ?? this.status,
      storageMode: storageMode ?? this.storageMode,
      rootPath: rootPath ?? this.rootPath,
      summary: summary ?? this.summary,
      goals: goals ?? this.goals,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      tags: tags ?? this.tags,
      customFields: customFields ?? this.customFields,
      milestones: milestones ?? this.milestones,
      deliverables: deliverables ?? this.deliverables,
      members: members ?? this.members,
      logs: logs ?? this.logs,
      fileMetadata: fileMetadata ?? this.fileMetadata,
      archiveInfo: archiveInfo ?? this.archiveInfo,
      starred: starred ?? this.starred,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
