import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/cache.dart';
import '../services/perf.dart';
import '../services/push.dart';

class AppState extends ChangeNotifier {
  Profile? profile;
  List<Project> projects = [];
  List<Profile> users = [];
  List<AppNotification> notifications = [];
  List<TaskItem> myTasks = [];
  Set<String> focus = {};
  int unread = 0;

  /// true لما تكون البيانات جاية من الكاش (أول ما التطبيق يفتح)
  bool hydrated = false;
  /// الجلسة انتهت أو الـrefresh token اتلغى — بنعرض رسالة واضحة في شاشة الدخول
  bool sessionExpired = false;
  bool _manualLogout = false;
  StreamSubscription<AuthState>? _authSub;
  bool loading = true;
  bool refreshing = false;
  String? error;
  String? lastError;
  RealtimeChannel? _channel;

  bool get signedIn => Supabase.instance.client.auth.currentSession != null;
  bool get isAdmin => profile?.role == AppRole.admin;
  bool get canManage => profile?.role == AppRole.admin || profile?.role == AppRole.manager;
  bool get canEdit => profile?.role != AppRole.viewer;

  /// أول فتحة في العمر: مفيش كاش خالص
  bool get firstRun => !hydrated && myTasks.isEmpty && projects.isEmpty;

  void _watchAuth() {
    _authSub?.cancel();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedOut && !_manualLogout && profile != null) {
        profile = null;
        sessionExpired = true;
        hydrated = false;
        myTasks = [];
        projects = [];
        notifyListeners();
      }
    });
  }

  Future<void> boot() async {
    _watchAuth();
    loading = true;
    error = null;
    notifyListeners();
    if (!signedIn) {
      loading = false;
      notifyListeners();
      return;
    }
    final sw = Perf.start('boot');
    Cache.setScope(Api.userId);
    Api.resetRequests();

    // 1) عرض فوري من الكاش — صفر طلبات شبكة
    _applyCache();

    // 2) موجة واحدة بس على الشبكة.
    // قبل كده كانت موجتين (كاش بضرب الشبكة لما الكاش ناقص + تحديث) = كل طلب مرتين.
    await refreshAll();
    Perf.mark('boot', sw, requests: Api.requestCount, cached: hydrated);
  }

  /// بيعرض آخر بيانات محفوظة على الجهاز من غير أي طلب شبكة.
  void _applyCache() {
    try {
      final p = Cache.get('profile:${Api.userId}');
      if (p is Map) {
        profile = Profile.fromJson(Map<String, dynamic>.from(p));
        hydrated = true;
      }
      final pr = Cache.get('projects');
      if (pr is List) {
        projects = pr.map((e) => Project.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
      final t = Cache.get('tasks:mine:${Api.userId}');
      if (t is List) {
        myTasks = t.map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
      final n = Cache.get('notifications:${Api.userId}');
      if (n is List) {
        notifications = n.map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        unread = notifications.where((x) => !x.isRead).length;
      }
      final today = DateTime.now().toIso8601String().split('T').first;
      final f = Cache.get('focus:${Api.userId}:$today');
      if (f is List) focus = f.map((e) => '$e').toSet();
    } catch (_) {}
    if (hydrated) {
      loading = false;
      notifyListeners();
    }
  }

  /// دخول سريع مؤقت للأدمن (زرار في شاشة الدخول).
  Future<void> quickAdminSignIn() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await Api.quickAdminSignIn();
      Cache.setScope(Api.userId);
      await refreshAll();
      loading = false;
      notifyListeners();
    } catch (e) {
      error = 'مش قادر أدخل دلوقتي. جرب تاني.';
      loading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await Api.signIn(email, password);
      Cache.setScope(Api.userId);
      await refreshAll();
      loading = false;
      notifyListeners();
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

  /// موجة واحدة متوازية بدل سلسلة طلبات ورا بعض.
  Future<void> refreshAll() async {
    if (refreshing) return;
    refreshing = true;
    final sw = Perf.start('refresh');
    Api.resetRequests();
    try {
      final results = await Future.wait([
        Api.myProfile(fresh: true),
        Api.projects(fresh: true),
        Api.myTasks(fresh: true),
        Api.notifications(fresh: true),
        Api.todayFocus(fresh: true),
      ]);
      profile = results[0] as Profile;
      projects = results[1] as List<Project>;
      myTasks = results[2] as List<TaskItem>;
      notifications = results[3] as List<AppNotification>;
      focus = results[4] as Set<String>;
      unread = notifications.where((n) => !n.isRead).length;
      hydrated = true;
      if (!profile!.isActive) {
        await Api.signOut();
        throw ApiException('الحساب موقوف. كلم الأدمن.');
      }
      if (isAdmin || canManage) {
        try {
          users = await Api.users(fresh: true);
        } catch (e) {
          lastError = 'users: $e';
        }
      }
      _listenNotifications();
      unawaited(Push.init());
      error = null;
    } catch (e) {
      lastError = '$e';
      final msg = '$e'.toLowerCase();
      if (e is AuthException || msg.contains('jwt') || msg.contains('401')) {
        // الـrefresh token انتهى أو اتلغى — رجوع لشاشة الدخول برسالة واضحة
        profile = null;
        sessionExpired = true;
        hydrated = false;
        myTasks = [];
        projects = [];
        try {
          await Api.signOut();
        } catch (_) {}
      } else if (myTasks.isEmpty && projects.isEmpty) {
        error = 'مش قادر أجيب البيانات. اسحب لتحت وجرب تاني.';
      }
    } finally {
      refreshing = false;
      loading = false;
      notifyListeners();
      Perf.mark('refresh', sw, requests: Api.requestCount);
    }
  }

  Future<void> loadProjects({bool fresh = false}) async {
    projects = await Api.projects(fresh: fresh);
    notifyListeners();
  }

  Future<void> loadMyTasks({bool fresh = false}) async {
    myTasks = await Api.myTasks(fresh: fresh);
    notifyListeners();
  }

  Future<void> loadUsers({bool fresh = false}) async {
    users = await Api.users(fresh: fresh);
    notifyListeners();
  }

  Future<void> loadNotifications({bool fresh = false}) async {
    notifications = await Api.notifications(fresh: fresh);
    unread = notifications.where((n) => !n.isRead).length;
    notifyListeners();
  }

  Future<void> loadFocus({bool fresh = false}) async {
    focus = await Api.todayFocus(fresh: fresh);
    notifyListeners();
  }

  /// بعد أي تعديل: نحدّث الجزء المتأثر بس بدل إعادة تحميل كل حاجة.
  Future<void> reloadAfterTaskChange(String? taskId) async {
    await loadMyTasks(fresh: true);
    await loadProjects(fresh: true);
    if (taskId != null) Cache.remove('task:$taskId');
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
    Cache.remove('focus:${Api.userId}:${DateTime.now().toIso8601String().split('T').first}');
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
    notifications = notifications
        .map((n) => AppNotification(
              id: n.id,
              kind: n.kind,
              title: n.title,
              body: n.body,
              taskId: n.taskId,
              isRead: true,
              createdAt: n.createdAt,
            ))
        .toList();
    unread = 0;
    Cache.remove('notifications:${Api.userId}');
    notifyListeners();
  }

  Future<void> logout() async {
    _manualLogout = true;
    sessionExpired = false;
    _channel?.unsubscribe();
    final scope = Api.userId;
    await Push.clearToken();
    await Api.signOut();
    await Cache.clearScope(scope);
    profile = null;
    projects = [];
    users = [];
    notifications = [];
    myTasks = [];
    focus = {};
    unread = 0;
    hydrated = false;
    notifyListeners();
  }
}
