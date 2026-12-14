import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import 'cache.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class Api {
  static SupabaseClient get client => Supabase.instance.client;

  static String get userId => client.auth.currentUser?.id ?? '';

  /// عدد الطلبات الشبكية من آخر تصفير (لقياس الأداء).
  static int requestCount = 0;
  static void resetRequests() => requestCount = 0;

  static Future<List<Map<String, dynamic>>> _cachedList(
    String key,
    Future<List<Map<String, dynamic>>> Function() fetch, {
    bool fresh = false,
  }) async {
    if (!fresh) {
      final hit = Cache.get(key);
      if (hit is List && hit.isNotEmpty) {
        return hit.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    }
    requestCount++;
    final rows = await fetch();
    Cache.put(key, rows);
    return rows;
  }

  static Future<Map<String, dynamic>> _cachedMap(
    String key,
    Future<Map<String, dynamic>> Function() fetch, {
    bool fresh = false,
  }) async {
    if (!fresh) {
      final hit = Cache.get(key);
      if (hit is Map) return Map<String, dynamic>.from(hit);
    }
    requestCount++;
    final row = await fetch();
    Cache.put(key, row);
    return row;
  }

  // ---------- auth ----------
  static Future<AuthResponse> signIn(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  static Future<void> signOut() => client.auth.signOut();

  static Future<void> changePassword(String password) =>
      client.auth.updateUser(UserAttributes(password: password));

  static Future<Profile> myProfile({bool fresh = false}) async {
    final row = await _cachedMap('profile:$userId',
        () => client.from('profiles').select().eq('id', userId).single(),
        fresh: fresh);
    return Profile.fromJson(row);
  }

  // ---------- profiles / users ----------
  static Future<List<Profile>> users({bool fresh = false}) async {
    final rows = await _cachedList('users',
        () => client.from('profiles').select().order('created_at'),
        fresh: fresh);
    return rows.map((e) => Profile.fromJson(e)).toList();
  }

  /// إنشاء مستخدم جديد من داخل التطبيق عن طريق الأدمن.
  /// بنستخدم عميل منفصل عشان جلسة الأدمن ما تتأثرش.
  static Future<Profile> createUser({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    final session = client.auth.currentSession;
    if (session == null) throw ApiException('الجلسة انتهت، سجل دخول تاني.');
    dynamic created;
    try {
      created = await client.rpc('admin_create_user', params: {
        'p_email': email.trim(),
        'p_password': password,
        'p_full_name': fullName.trim(),
        'p_role': role.code,
      });
    } on PostgrestException catch (e) {
      throw ApiException(_createUserMessage(e.message));
    } catch (e) {
      throw ApiException('مش قادر أعمل الحساب: $e');
    }
    final newId = created is String ? created : null;
    if (newId == null) throw ApiException('تعذر إنشاء الحساب');
    final row = await client.from('profiles').select().eq('id', newId).single();
    return Profile.fromJson(row);
  }


  /// ترجمة أخطاء دالة إنشاء الحساب لرسائل مفهومة.
  static String _createUserMessage(String raw) {
    final m = raw.toLowerCase();
    if (m.contains('email_exists')) return 'الإيميل ده مستخدم قبل كده، جرّب إيميل تاني.';
    if (m.contains('weak_password')) return 'الباسورد قصير، ٦ حروف على الأقل.';
    if (m.contains('bad_email')) return 'الإيميل مش صحيح.';
    if (m.contains('bad_role')) return 'الدور مش معروف.';
    if (m.contains('not_admin')) return 'الحساب ده مش أدمن، مش مسموح له يعمل حسابات.';
    return 'مش قادر أعمل الحساب: $raw';
  }

  static Future<void> updateUser(String id, {AppRole? role, bool? isActive, String? fullName}) async {
    final patch = <String, dynamic>{};
    if (role != null) patch['role'] = role.code;
    if (isActive != null) patch['is_active'] = isActive;
    if (fullName != null) patch['full_name'] = fullName;
    if (patch.isEmpty) return;
    await client.from('profiles').update(patch).eq('id', id);
  }

  /// عدد التاسكات المسندة لمستخدم (بيتعرض قبل تأكيد حذفه).
  static Future<int> assignedTaskCount(String id) async {
    final res = await client.from('tasks').select('id').eq('assignee_id', id).isFilter('deleted_at', null).count();
    return res.count;
  }

  /// حذف مستخدم نهائيًا — دالة SQL بصلاحيات عالية (SECURITY DEFINER)
  /// بتتحقق من إن الطالب أدمن، وتمنع حذف النفس وآخر أدمن، وتسجل الإجراء.
  static Future<Map<String, dynamic>> deleteUser(String id) async {
    try {
      final res = await client.rpc('admin_delete_user', params: {'p_user_id': id});
      Cache.removeWhere((k) => k.startsWith('users') || k.startsWith('tasks:') || k == 'projects');
      return (res is Map) ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    } on PostgrestException catch (e) {
      final m = e.message;
      if (m.contains('cannot_delete_self')) throw ApiException('مش مسموح تحذف حسابك انت.');
      if (m.contains('last_admin')) throw ApiException('ده آخر أدمن في النظام، مينفعش يتحذف.');
      if (m.contains('not_allowed')) throw ApiException('مش مسموح لك تحذف مستخدمين.');
      if (m.contains('not_found')) throw ApiException('المستخدم مش موجود.');
      throw ApiException('تعذر حذف المستخدم: $m');
    }
  }

  // ---------- projects ----------
  static Future<List<Project>> projects({bool fresh = false}) async {
    final res = await _cachedList('projects', () async {
      // الطلبين في نفس اللحظة بدل ما يكونوا ورا بعض
      final results = await Future.wait([
        client.from('projects').select().order('created_at', ascending: false),
        client.from('project_progress').select(),
      ]);
      final rows = results[0];
      final progress = results[1];
      final byId = {for (final p in progress) p['project_id'] as String: p};
      return rows.map((row) {
        final m = Map<String, dynamic>.from(row);
        final prog = byId[m['id']];
        if (prog != null) {
          m['total_tasks'] = prog['total_tasks'];
          m['done_tasks'] = prog['done_tasks'];
          m['percent'] = prog['percent'];
        }
        return m;
      }).toList();
    }, fresh: fresh);
    return res.map(Project.fromJson).toList();
  }

  static Future<Project> createProject(String name, String description, {String color = '#0B6E5A'}) async {
    final row = await client
        .from('projects')
        .insert({'name': name, 'description': description, 'color': color, 'created_by': userId, 'owner_id': userId})
        .select()
        .single();
    await client.from('project_members').insert({'project_id': row['id'], 'user_id': userId, 'role': 'manager'});
    return Project.fromJson(row);
  }

  static Future<void> updateProject(String id, {String? name, String? description}) async {
    final patch = <String, dynamic>{};
    if (name != null) patch['name'] = name;
    if (description != null) patch['description'] = description;
    if (patch.isEmpty) return;
    await client.from('projects').update(patch).eq('id', id);
  }

  static Future<void> deleteProject(String id) async {
    final res = await client.from('projects').delete().eq('id', id).select('id');
    _dropTaskCaches();
    // تأكيد إن الصف اتشال فعلًا من السيرفر (مش بس رجع 204/200)
    final rows = res is List ? res : const [];
    if (rows.isNotEmpty) throw ApiException('المشروع لسه موجود على السيرفر، الحذف متمّش. جرّب تاني.');
    final check = await client.from('projects').select('id').eq('id', id);
    if (check is List && check.isNotEmpty) throw ApiException('المشروع لسه موجود على السيرفر، الحذف متمّش. جرّب تاني.');
  }

  static Future<void> addProjectMember(String projectId, String userId, AppRole role) async {
    await client.from('project_members').upsert(
        {'project_id': projectId, 'user_id': userId, 'role': role.code},
        onConflict: 'project_id,user_id');
  }

  static Future<List<ProjectMember>> projectMembers(String projectId) async {
    final rows = await client.from('project_members')
        .select('user_id, role, role_id, profiles(*), app_roles(key, name)')
        .eq('project_id', projectId);
    return rows.map((e) {
      final prof = Profile.fromJson((e['profiles'] as Map).cast<String, dynamic>());
      final role = (e['app_roles'] as Map?)?.cast<String, dynamic>();
      return ProjectMember(
        profile: prof,
        roleKey: (role?['key'] as String?) ?? (e['role'] as String? ?? 'member'),
        roleName: (role?['name'] as String?) ?? (e['role'] as String? ?? 'عضو'),
      );
    }).toList();
  }

  /// عدد الأعضاء الحقيقي في المشروع (الدالة بترجع null لو المستخدم مالوش حق يشوف المشروع).
  static Future<int?> projectMemberCount(String projectId) async {
    try {
      final res = await client.rpc('project_member_count', params: {'p_project': projectId});
      if (res is int) return res;
      if (res is num) return res.toInt();
      if (res is String) return int.tryParse(res);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// صلاحيات المستخدم الحالي داخل مشروع معيّن (مفاتيح زي view_members و change_member_role).
  static Future<Set<String>> myProjectPermissions(String projectId) async {
    try {
      final res = await client.rpc('my_project_permissions', params: {'p_project': projectId});
      if (res is List) return res.map((e) => e.toString()).toSet();
      return <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  /// الأدوار المتاحة (الأساسية + اللي الأدمن عملها).
  static Future<List<AppRoleDef>> roles() async {
    final rows = await client.from('app_roles').select('id, key, name, is_builtin, is_owner').order('is_builtin', ascending: false);
    return rows.map((e) => AppRoleDef(
          id: e['id'] as String,
          key: e['key'] as String? ?? '',
          name: e['name'] as String,
          isBuiltin: e['is_builtin'] as bool? ?? false,
          isOwner: e['is_owner'] as bool? ?? false,
        )).toList();
  }

  /// كتالوج الصلاحيات.
  static Future<List<PermissionDef>> permissions() async {
    final rows = await client.from('app_permissions').select('key, label, grp, position').order('position');
    return rows.map((e) => PermissionDef(
          key: e['key'] as String,
          label: e['label'] as String,
          group: e['grp'] as String? ?? 'general',
        )).toList();
  }

  static Future<Set<String>> rolePermissions(String roleId) async {
    final rows = await client.from('role_permissions').select('permission_key').eq('role_id', roleId);
    return rows.map((e) => e['permission_key'] as String).toSet();
  }

  static Future<String> createRole(String name, Set<String> keys) async {
    final row = await client.from('app_roles').insert({'name': name}).select('id').single();
    final id = row['id'] as String;
    await _writeRolePermissions(id, keys);
    return id;
  }

  static Future<void> updateRole(String roleId, String name, Set<String> keys) async {
    await client.from('app_roles').update({'name': name, 'updated_at': DateTime.now().toIso8601String()}).eq('id', roleId);
    await _writeRolePermissions(roleId, keys);
  }

  static Future<void> _writeRolePermissions(String roleId, Set<String> keys) async {
    await client.from('role_permissions').delete().eq('role_id', roleId);
    if (keys.isEmpty) return;
    await client.from('role_permissions')
        .insert([for (final k in keys) {'role_id': roleId, 'permission_key': k}]);
  }

  static Future<void> deleteRole(String roleId) async {
    await client.from('app_roles').delete().eq('id', roleId);
  }

  static Future<void> setMemberRole(String projectId, String userId, String roleKey) async {
    await client.from('project_members').update({'role': roleKey, 'role_id': null}).eq('project_id', projectId).eq('user_id', userId);
  }

  // ---------- lists ----------
  static Future<List<TaskListModel>> lists(String projectId, {bool fresh = false}) async {
    final res = await _cachedList('lists:$projectId', () async {
      final results = await Future.wait([
        client
            .from('task_lists')
            .select()
            .eq('project_id', projectId)
            .isFilter('deleted_at', null)
            .order('position')
            .order('created_at'),
        client.from('list_progress').select().eq('project_id', projectId),
      ]);
      final rows = results[0];
      final progress = results[1];
      final byId = {for (final p in progress) p['list_id'] as String: p};
      return rows.map((row) {
        final m = Map<String, dynamic>.from(row);
        final prog = byId[m['id']];
        if (prog != null) {
          m['total_tasks'] = prog['total_tasks'];
          m['done_tasks'] = prog['done_tasks'];
          m['percent'] = prog['percent'];
        }
        return m;
      }).toList();
    }, fresh: fresh);
    return res.map(TaskListModel.fromJson).toList();
  }

  static Future<TaskListModel> createList(String projectId, String title, {String description = '', bool isPrivate = false}) async {
    final row = await client
        .from('task_lists')
        .insert({
          'project_id': projectId,
          'title': title,
          'description': description,
          'is_private': isPrivate,
          'created_by': userId,
        })
        .select()
        .single();
    return TaskListModel.fromJson(row);
  }

  // ---------- tasks ----------
  static const _taskSelect =
      '*, assignee:profiles!tasks_assignee_id_fkey(id, full_name), task_lists(title), projects(name)';

  /// قائمة المستخدم الشخصية (بتتعمل أوتوماتيك على السيرفر أول مرة).
  static Future<String> ensurePersonalList() async {
    final id = await client.rpc('ensure_personal_list');
    return id as String;
  }

  static Future<List<TaskItem>> tasksForList(String listId, {bool fresh = false}) async {
    final rows = await _cachedList(
        'tasks:list:$listId',
        () => client
            .from('tasks')
            .select(_taskSelect)
            .eq('list_id', listId)
            .isFilter('deleted_at', null)
            .order('position')
            .order('created_at'),
        fresh: fresh);
    return rows.map(TaskItem.fromJson).toList();
  }

  static Future<List<TaskItem>> myTasks({bool fresh = false}) async {
    final rows = await _cachedList(
        'tasks:mine:$userId',
        () => client
            .from('tasks')
            .select(_taskSelect)
            .eq('assignee_id', userId)
            .isFilter('deleted_at', null)
            .order('created_at', ascending: false),
        fresh: fresh);
    return rows.map(TaskItem.fromJson).toList();
  }

  static Future<TaskItem> task(String id, {bool fresh = false}) async {
    final row = await _cachedMap(
        'task:$id', () => client.from('tasks').select(_taskSelect).eq('id', id).single(),
        fresh: fresh);
    return TaskItem.fromJson(row);
  }

  static Future<TaskItem> createTask({
    required String listId,
    required String? projectId,
    required String title,
    String description = '',
    TaskStatus status = TaskStatus.todo,
    TaskPriority priority = TaskPriority.medium,
    String? assigneeId,
    DateTime? dueDate,
    bool isPrivate = false,
  }) async {
    final row = await client
        .from('tasks')
        .insert({
          'list_id': listId,
          'project_id': projectId,
          'title': title,
          'description': description,
          'priority': priority.code,
          'status': status.code,
          'assignee_id': assigneeId,
          'due_date': dueDate?.toIso8601String().split('T').first,
          'is_private': isPrivate,
          'created_by': userId,
        })
        .select(_taskSelect)
        .single();
    return TaskItem.fromJson(row);
  }

  static Future<void> updateTask(String id, Map<String, dynamic> patch) async {
    if (patch.containsKey('status')) {
      final s = patch['status'] as String;
      patch['completed_at'] = s == 'todo' ? null : DateTime.now().toIso8601String();
    }
    await client.from('tasks').update(patch).eq('id', id);
  }

  static Future<void> setStatus(String taskId, TaskStatus status) =>
      updateTask(taskId, {'status': status.code});

  static void _dropTaskCaches() {
    Cache.removeWhere((k) => k.startsWith('tasks:') || k.startsWith('lists:') || k.startsWith('projects') || k == 'projects');
  }

  /// حذف ناعم: العنصر يختفي من الواجهة، والتراجع ممكن لخمس ثواني.
  static Future<void> deleteTask(String id) async {
    await client.rpc('delete_task', params: {'p_task_id': id});
    final chk = await client.from('tasks').select('deleted_at').eq('id', id).maybeSingle();
    if (chk == null || chk['deleted_at'] == null) {
      throw ApiException('التاسك مااتحذفش على السيرفر، جرّب تاني.');
    }
    Cache.remove('task:$id');
    Cache.remove('notes:$id');
    Cache.remove('log:$id');
    _dropTaskCaches();
  }

  static Future<void> restoreTask(String id) async {
    await client.rpc('restore_task', params: {'p_task_id': id});
    Cache.remove('task:$id');
    Cache.remove('notes:$id');
    _dropTaskCaches();
  }

  static Future<void> deleteList(String id) async {
    await client.rpc('delete_list', params: {'p_list_id': id});
    final chk = await client.from('task_lists').select('deleted_at').eq('id', id).maybeSingle();
    if (chk == null || chk['deleted_at'] == null) {
      throw ApiException('الليست ماتحذفتش على السيرفر، جرّب تاني.');
    }
    _dropTaskCaches();
  }

  static Future<void> updateList(String id, {String? title, String? description}) async {
    final patch = <String, dynamic>{};
    if (title != null) patch['title'] = title;
    if (description != null) patch['description'] = description;
    if (patch.isEmpty) return;
    await client.from('task_lists').update(patch).eq('id', id);
    Cache.remove('lists');
    _dropTaskCaches();
  }

  static Future<void> restoreList(String id) async {
    await client.rpc('restore_list', params: {'p_list_id': id});
    _dropTaskCaches();
  }

  static Future<List<TaskNote>> notes(String taskId, {bool fresh = false}) async {
    final rows = await _cachedList(
        'notes:$taskId',
        () => client
            .from('task_notes')
            .select('*, author:profiles!task_notes_author_id_fkey(full_name)')
            .eq('task_id', taskId)
            .isFilter('deleted_at', null)
            .order('created_at', ascending: false),
        fresh: fresh);
    return rows.map(TaskNote.fromJson).toList();
  }

  static Future<void> addTextNote(String taskId, String body) async {
    await client.from('task_notes').insert({
      'task_id': taskId,
      'author_id': userId,
      'kind': 'text',
      'body': body,
    });
    await _touchTask(taskId);
  }

  /// بيحرّك «آخر تحديث» على التاسك بعد أي نشاط (ملاحظة/صورة/تسجيل).
  static Future<void> _touchTask(String taskId) async {
    try {
      await client.from('tasks').update({'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', taskId);
    } catch (_) {
      // لو الصلاحية مش سامحة، مش مشكلة — الملاحظة نفسها اتحفظت.
    }
  }

  static Future<void> addMediaNote({
    required String taskId,
    required NoteKind kind,
    required Uint8List bytes,
    required String extension,
    String body = '',
    int? durationSeconds,
  }) async {
    final path = '$taskId/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await client.storage.from(AppConfig.mediaBucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    await client.from('task_notes').insert({
      'task_id': taskId,
      'author_id': userId,
      'kind': kind.code,
      'body': body,
      'media_path': path,
      'duration_seconds': durationSeconds,
    });
    await _touchTask(taskId);
  }

  static Future<String> signedMediaUrl(String path) =>
      client.storage.from(AppConfig.mediaBucket).createSignedUrl(path, 3600);

  static Future<List<StatusLogEntry>> statusLog(String taskId, {bool fresh = false}) async {
    final rows = await _cachedList(
        'log:$taskId',
        () => client
            .from('task_status_log')
            .select('*, changer:profiles!task_status_log_changed_by_fkey(full_name)')
            .eq('task_id', taskId)
            .order('created_at', ascending: false),
        fresh: fresh);
    return rows.map(StatusLogEntry.fromJson).toList();
  }

  // ---------- visibility ----------
  static Future<Map<String, bool>> taskVisibility(String taskId) async {
    final rows = await client.from('task_visibility').select('user_id, can_view').eq('task_id', taskId);
    return {for (final r in rows) r['user_id'] as String: r['can_view'] as bool};
  }

  static Future<void> setTaskVisibility(String taskId, Map<String, bool> map) async {
    await client.rpc('set_task_visibility', params: {
      'p_task': taskId,
      'p_map': [
        for (final e in map.entries) {'user_id': e.key, 'can_view': e.value}
      ],
    });
  }

  static Future<Map<String, bool>> listVisibility(String listId) async {
    final rows = await client.from('list_visibility').select('user_id, can_view').eq('list_id', listId);
    return {for (final r in rows) r['user_id'] as String: r['can_view'] as bool};
  }

  /// الحفظ بيحصل على السيرفر في RPC واحدة: بتكتب الصفوف وتفعّل is_private
  /// لو فيه حد متشال، فالتقييد بيتطبق فعلاً في RLS.
  static Future<void> setListVisibility(String listId, Map<String, bool> map) async {
    await client.rpc('set_list_visibility', params: {
      'p_list': listId,
      'p_map': [
        for (final e in map.entries) {'user_id': e.key, 'can_view': e.value}
      ],
    });
  }

  // ---------- focus (هشتغل عليه النهاردة) ----------
  static Future<Set<String>> todayFocus({bool fresh = false}) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    final rows = await _cachedList(
        'focus:$userId:$today',
        () => client.from('task_focus').select('task_id').eq('user_id', userId).eq('focus_date', today),
        fresh: fresh);
    return rows.map((e) => e['task_id'] as String).toSet();
  }

  static Future<void> toggleFocus(String taskId, bool on) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    if (on) {
      await client.from('task_focus').upsert(
          {'task_id': taskId, 'user_id': userId, 'focus_date': today},
          onConflict: 'task_id,user_id,focus_date');
    } else {
      await client.from('task_focus').delete().eq('task_id', taskId).eq('user_id', userId).eq('focus_date', today);
    }
  }

  // ---------- notifications ----------
  static Future<List<AppNotification>> notifications({bool fresh = false}) async {
    final rows = await _cachedList(
        'notifications:$userId',
        () => client
            .from('notifications')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(60),
        fresh: fresh);
    return rows.map(AppNotification.fromJson).toList();
  }

  static Future<int> unreadCount() async {
    final rows = await client
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return rows.length;
  }

  static Future<void> markAllRead() async {
    await client.from('notifications').update({'is_read': true}).eq('user_id', userId).eq('is_read', false);
  }

  static Future<void> markRead(String id) async {
    await client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  static RealtimeChannel subscribeNotifications(void Function(AppNotification) onNew) {
    return client
        .channel('notif-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) {
            try {
              onNew(AppNotification.fromJson(payload.newRecord));
            } catch (_) {}
          },
        )
        .subscribe();
  }
}

extension ApiMembers on Api {
  static Future<void> removeProjectMember(String projectId, String userId) async {
    await Api.client.from('project_members').delete().eq('project_id', projectId).eq('user_id', userId);
  }
}
