import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/role_home.dart';
import '../../app/router.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../../features/discover/providers/swipe_controller.dart';
import 'notification_target.dart';

/// Opens the right screen when a push notification is tapped.
///
/// A tap can START the app, before the saved session has been restored — so it
/// is held until there is a signed-in user with a role, then followed.
final pushTapHandlerProvider = Provider<void>((ref) {
  Map<String, String>? pending;

  void follow() {
    final user = ref.read(authStateProvider).valueOrNull;
    final tap = pending;
    if (tap == null || user == null || !user.isAppRole) return;
    pending = null;

    final router = ref.read(goRouterProvider);
    final target = notificationTarget(
          type: tap['type'],
          data: tap,
          role: user.role,
          uid: user.uid,
        ) ??
        NotificationTarget('/${user.role}/notifications');

    if (target.isHome) {
      // The deck on screen was loaded before the like behind this push.
      reloadDeck(ref.invalidate, user.role);
      router.go(target.route);
      return;
    }

    final top = router.routerDelegate.currentConfiguration.lastOrNull;
    // Already reading this conversation: do not stack a second copy of it.
    if (top is ImperativeRouteMatch &&
        top.matchedLocation == target.route &&
        target.extra != null &&
        mapEquals(_chatKey(top.matches.extra), _chatKey(target.extra))) {
      return;
    }

    // Started by the tap: still on the welcome screen. Put the home screen
    // underneath first, so Back leads into the app instead of out of it.
    if (top == null || top.matchedLocation == '/') {
      router.go(roleHome(user.role));
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => router.push(target.route, extra: target.extra));
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    router.push(target.route, extra: target.extra);
  }

  void onTap(RemoteMessage? message) {
    if (message == null) return;
    pending = message.data.map((k, v) => MapEntry(k, '$v'));
    follow();
  }

  final opened = FirebaseMessaging.onMessageOpenedApp.listen(onTap);
  ref.onDispose(opened.cancel);
  unawaited(FirebaseMessaging.instance
      .getInitialMessage()
      .then(onTap)
      .catchError((Object e) => debugPrint('[push] initial message: $e')));
  ref.listen(authStateProvider, (_, _) => follow());
});

Map<String, Object?> _chatKey(Object? extra) =>
    {'matchId': extra is Map ? extra['matchId'] : null};
