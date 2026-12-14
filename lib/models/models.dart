import 'package:characters/characters.dart';
enum AppRole { admin, manager, member, viewer }

extension AppRoleX on AppRole {
  String get code => name;
  String get label => switch (this) {
        AppRole.admin => 'أدمن',
        AppRole.manager => 'مدير مشروع',
        AppRole.member => 'عضو',
        AppRole.viewer => 'مشاهد',
      };
  String get hint => switch (this) {
        AppRole.admin => 'صلاحية كاملة على كل المشاريع والمستخدمين',
        AppRole.manager => 'ينشئ مشاريع وليستات ويكلف الأعضاء',
        AppRole.member => 'يشتغل على التاسكات المسندة له',
        AppRole.viewer => 'يشوف بس من غير تعديل',
      };
  bool get canEdit => this != AppRole.viewer;

  static AppRole parse(String? value) {
    switch (value) {
      case 'admin':
        return AppRole.admin;
      case 'manager':
        return AppRole.manager;
      case 'viewer':
        return AppRole.viewer;
      default:
        return AppRole.member;
    }
  }
}

enum TaskStatus { todo, inProgress, done, issue }

extension TaskStatusX on TaskStatus {
  String get code => switch (this) {
        TaskStatus.todo => 'todo',
        TaskStatus.inProgress => 'in_progress',
        TaskStatus.done => 'done',
        TaskStatus.issue => 'issue',
      };
  String get label => switch (this) {
        TaskStatus.todo => 'لسه',
        TaskStatus.inProgress => 'شغال',
        TaskStatus.done => 'خلص',
        TaskStatus.issue => 'خلص بس فيه مشكلة',
      };
  String get shortLabel => switch (this) {
        TaskStatus.todo => 'لسه',
        TaskStatus.inProgress => 'شغال',
        TaskStatus.done => 'خلص',
        TaskStatus.issue => 'فيه مشكلة',
      };
  static TaskStatus parse(String? value) {
    switch (value) {
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'done':
        return TaskStatus.done;
      case 'issue':
        return TaskStatus.issue;
      default:
        return TaskStatus.todo;
    }
  }
}

enum NoteKind { text, image, audio }

extension NoteKindX on NoteKind {
  String get code => name;
  static NoteKind parse(String? value) => switch (value) {
        'image' => NoteKind.image,
        'audio' => NoteKind.audio,
        _ => NoteKind.text,
      };
}

class Profile {
  final String id;
  final String fullName;
  final String email;
  final AppRole role;
  final bool isActive;

  Profile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isActive,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        fullName: (json['full_name'] as String?)?.trim().isNotEmpty == true
            ? json['full_name'] as String
            : (json['email'] as String? ?? ''),
        email: json['email'] as String? ?? '',
        role: AppRoleX.parse(json['role'] as String?),
        isActive: json['is_active'] as bool? ?? true,
      );

  String get initials => fullName.trim().isEmpty ? '؟' : fullName.trim().characters.first;
}

class Project {
  final String id;
  final String name;
  final String description;
  final String color;
  final String? createdBy;
  final int totalTasks;
  final int doneTasks;
  final int percent;

  Project({
    required this.id,
    required this.name,
    required this.description,
    required this.color,
    required this.createdBy,
    this.totalTasks = 0,
    this.doneTasks = 0,
    this.percent = 0,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        color: json['color'] as String? ?? '#0B6E5A',
        createdBy: json['created_by'] as String?,
        totalTasks: (json['total_tasks'] as num?)?.toInt() ?? 0,
        doneTasks: (json['done_tasks'] as num?)?.toInt() ?? 0,
        percent: (json['percent'] as num?)?.toInt() ?? 0,
      );

  Project copyWith({int? totalTasks, int? doneTasks, int? percent}) => Project(
        id: id,
        name: name,
        description: description,
        color: color,
        createdBy: createdBy,
        totalTasks: totalTasks ?? this.totalTasks,
        doneTasks: doneTasks ?? this.doneTasks,
        percent: percent ?? this.percent,
      );
}

class TaskListModel {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final bool isPrivate;
  final String? createdBy;
  final int totalTasks;
  final int doneTasks;
  final int percent;

  TaskListModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.isPrivate,
    required this.createdBy,
    this.totalTasks = 0,
    this.doneTasks = 0,
    this.percent = 0,
  });

  factory TaskListModel.fromJson(Map<String, dynamic> json) => TaskListModel(
        id: json['id'] as String,
        projectId: json['project_id'] as String,
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        isPrivate: json['is_private'] as bool? ?? false,
        createdBy: json['created_by'] as String?,
        totalTasks: (json['total_tasks'] as num?)?.toInt() ?? 0,
        doneTasks: (json['done_tasks'] as num?)?.toInt() ?? 0,
        percent: (json['percent'] as num?)?.toInt() ?? 0,
      );
}

enum TaskPriority { low, medium, high, urgent }

extension TaskPriorityX on TaskPriority {
  String get code => switch (this) {
        TaskPriority.low => 'low',
        TaskPriority.medium => 'medium',
        TaskPriority.high => 'high',
        TaskPriority.urgent => 'urgent',
      };
  String get label => switch (this) {
        TaskPriority.low => 'منخفضة',
        TaskPriority.medium => 'متوسطة',
        TaskPriority.high => 'عالية',
        TaskPriority.urgent => 'عاجلة',
      };
  static TaskPriority parse(String? v) => switch (v) {
        'low' => TaskPriority.low,
        'high' => TaskPriority.high,
        'urgent' => TaskPriority.urgent,
        _ => TaskPriority.medium,
      };
}

class TaskItem {
  final String id;
  final String? listId;
  final String? projectId;
  final TaskPriority priority;
  final String title;
  final String description;
  final TaskStatus status;
  final String? assigneeId;
  final String? assigneeName;
  final DateTime? dueDate;
  final bool isPrivate;
  final String? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? projectName;
  final String? listTitle;

  TaskItem({
    required this.id,
    required this.listId,
    required this.projectId,
    this.priority = TaskPriority.medium,
    required this.title,
    required this.description,
    required this.status,
    required this.assigneeId,
    required this.assigneeName,
    required this.dueDate,
    required this.isPrivate,
    required this.createdBy,
    required this.createdAt,
    this.updatedAt,
    this.projectName,
    this.listTitle,
  });

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    final assignee = json['assignee'] as Map<String, dynamic>?;
    final list = json['task_lists'] as Map<String, dynamic>?;
    final project = json['projects'] as Map<String, dynamic>?;
    return TaskItem(
      id: json['id'] as String,
      listId: json['list_id'] as String?,
      projectId: json['project_id'] as String?,
      priority: TaskPriorityX.parse(json['priority'] as String?),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: TaskStatusX.parse(json['status'] as String?),
      assigneeId: json['assignee_id'] as String?,
      assigneeName: assignee?['full_name'] as String?,
      dueDate: json['due_date'] != null ? DateTime.tryParse(json['due_date'] as String) : null,
      isPrivate: json['is_private'] as bool? ?? false,
      createdBy: json['created_by'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      projectName: project?['name'] as String?,
      listTitle: list?['title'] as String?,
    );
  }
}

class TaskNote {
  final String id;
  final String taskId;
  final String? authorId;
  final String? authorName;
  final NoteKind kind;
  final String body;
  final String? mediaPath;
  final int? durationSeconds;
  final DateTime createdAt;

  TaskNote({
    required this.id,
    required this.taskId,
    required this.authorId,
    required this.authorName,
    required this.kind,
    required this.body,
    required this.mediaPath,
    required this.durationSeconds,
    required this.createdAt,
  });

  factory TaskNote.fromJson(Map<String, dynamic> json) => TaskNote(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        authorId: json['author_id'] as String?,
        authorName: (json['author'] as Map<String, dynamic>?)?['full_name'] as String?,
        kind: NoteKindX.parse(json['kind'] as String?),
        body: json['body'] as String? ?? '',
        mediaPath: json['media_path'] as String?,
        durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}

class StatusLogEntry {
  final String id;
  final TaskStatus? from;
  final TaskStatus to;
  final String? changerName;
  final DateTime createdAt;

  StatusLogEntry({
    required this.id,
    required this.from,
    required this.to,
    required this.changerName,
    required this.createdAt,
  });

  factory StatusLogEntry.fromJson(Map<String, dynamic> json) => StatusLogEntry(
        id: json['id'] as String,
        from: json['from_status'] == null ? null : TaskStatusX.parse(json['from_status'] as String?),
        to: TaskStatusX.parse(json['to_status'] as String?),
        changerName: (json['changer'] as Map<String, dynamic>?)?['full_name'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}

class AppNotification {
  final String id;
  final String kind;
  final String title;
  final String body;
  final String? taskId;
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.taskId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String,
        kind: json['kind'] as String? ?? 'system',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        taskId: json['task_id'] as String?,
        isRead: json['is_read'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}


/// عضو مشروع مع دوره (الدور بقى كيان حقيقي في app_roles).
class ProjectMember {
  final Profile profile;
  final String roleKey;
  final String roleName;
  const ProjectMember({required this.profile, required this.roleKey, required this.roleName});
}

/// تعريف دور: أساسي أو مخصص عمله الأدمن.
class AppRoleDef {
  final String id;
  final String key;
  final String name;
  final bool isBuiltin;
  final bool isOwner;
  const AppRoleDef({
    required this.id,
    required this.key,
    required this.name,
    required this.isBuiltin,
    required this.isOwner,
  });
}


/// صلاحية واحدة من الكتالوج.
class PermissionDef {
  final String key;
  final String label;
  final String group;
  const PermissionDef({required this.key, required this.label, required this.group});
}
