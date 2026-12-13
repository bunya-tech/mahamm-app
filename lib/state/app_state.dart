import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../services/api.dart';

class AppState extends ChangeNotifier {
  Profile? profile;
  List<Project> projects = [];
  List<Profile> users = [];
  List<AppNotification> notifications = [];
  Set<String> focus = {};
  int unread = 0;
  bool loading = true;
  String? error;
  String? lastError;
  RealtimeChannel? _channel;

  bool get signedIn => Supabase.instance.client.auth.currentSession != null;
  bool get isAdmin => profile?.role == AppRole.admin;
  bool get canManage => profile?.role == AppRole.admin || profile?.role == AppRole.manager;
  bool get canEdit => profile?.role != AppRole.viewer;

  Future<void> boot() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (signedIn) {
        await refreshAll();
      }
    } catch (e) {
      error = e.toString();
      profile = null;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> signIn(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await Api.signIn(email, password);
      await refreshAll();
    } on AuthException catch (e) {
      error = _authMessage(e.message);
      loading = false;
      notifyListeners();
      rethrow;
    } catch (e) {
      error = 'مش قادر أدخل دلوقتي. جرب تاني.';
      loading = false;
      notifyListeners();
      rethrow;
    }
  }

  String _authMessage(String raw) {
    final m = raw.toLowerCase();
    if (m.contains('invalid login')) return 'الإيميل أو الباسورد غلط.';
    if (m.contains('email not confirmed')) return 'الحساب محتاج تأكيد الإيميل. كلم الأدمن.';
    if (m.contains('network')) return 'النت واقع. جرب تاني.';
    return 'تعذر تسجيل الدخول. راجع البيانات وجرب تاني.';
  }

  Future<void> refreshAll() async {
    try {
      profile = await Api.myProfile();
    } catch (e) {
      lastError = 'profile: $e';
      rethrow;
    }
    if (!profile!.isActive) {
      await Api.signOut();
      throw ApiException('الحساب موقوف. كلم الأدمن.');
    }
    for (final step in <Future<void> Function()>[
      loadProjects,
      loadNotifications,
      loadFocus,
      if (isAdmin || canManage) loadUsers,
    ]) {
      try {
        await step();
      } catch (e) {
        lastError = '${lastError ?? ''} | $e';
      }
    }
    _listenNotifications();
    loading = false;
    notifyListeners();
  }

  Future<void> loadProjects() async {
    projects = await Api.projects();
    notifyListeners();
  }

  Future<void> loadUsers() async {
    users = await Api.users();
    notifyListeners();
  }

  Future<void> loadNotifications() async {
    notifications = await Api.notifications();
    unread = notifications.where((n) => !n.isRead).length;
    notifyListeners();
  }

  Future<void> loadFocus() async {
    focus = await Api.todayFocus();
    notifyListeners();
  }

  Future<void> toggleFocus(String taskId) async {
    final on = !focus.contains(taskId);
    if (on) {
      focus.add(taskId);
    } else {
      focus.remove(taskId);
    }
    notifyListeners();
    await Api.toggleFocus(taskId, on);
  }

  void _listenNotifications() {
    _channel?.unsubscribe();
    if (profile == null) return;
    _channel = Api.subscribeNotifications((n) {
      notifications.insert(0, n);
      if (!n.isRead) unread++;
      notifyListeners();
    });
  }

  Future<void> markNotificationsRead() async {
    await Api.markAllRead();
    notifications = notifications.map((n) => AppNotification(
          id: n.id,
          kind: n.kind,
          title: n.title,
          body: n.body,
          taskId: n.taskId,
          isRead: true,
          createdAt: n.createdAt,
        )).toList();
    unread = 0;
    notifyListeners();
  }

  Future<void> logout() async {
    _channel?.unsubscribe();
    await Api.signOut();
    profile = null;
    projects = [];
    users = [];
    notifications = [];
    focus = {};
    unread = 0;
    notifyListeners();
  }
}
