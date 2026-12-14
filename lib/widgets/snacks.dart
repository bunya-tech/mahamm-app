import 'package:flutter/material.dart';

/// مفتاح الرسائل العام: بيتسجل في MaterialApp عشان نقدر نقفل أي رسالة
/// من أي مكان (سكرول، تنقل بين الشاشات، ضغطة على الرسالة نفسها).
final GlobalKey<ScaffoldMessengerState> snackMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// بيقفل الرسالة الحالية بهدوء لو موجودة.
void dismissSnack() {
  final m = snackMessengerKey.currentState;
  if (m == null) return;
  m.hideCurrentSnackBar();
}

/// بيقفل الرسائل أول ما المستخدم يعمل سكرول — الرسالة مش المفروض تفضل
/// معلقة فوق الشاشة وهو بيتصفح.
class SnackDismissOnScroll extends StatelessWidget {
  final Widget child;
  const SnackDismissOnScroll({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is ScrollStartNotification || n is ScrollUpdateNotification) {
          dismissSnack();
        }
        return false;
      },
      child: child,
    );
  }
}

/// بيقفل الرسالة أول ما نتنقل لشاشة تانية.
class SnackDismissObserver extends NavigatorObserver {
  void _dismiss() => dismissSnack();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _dismiss();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _dismiss();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _dismiss();
}
