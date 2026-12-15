import '../../app/role_home.dart';

/// Where tapping a notification goes.
class NotificationTarget {
  const NotificationTarget(this.route, {this.extra, this.isHome = false});

  final String route;
  final Map<String, String>? extra;

  /// The role's home tab, shown in place rather than stacked on top.
  final bool isHome;
}

/// Maps a notification to its screen, or null when it has none. Shared by a
/// tapped push and the in-app inbox, so both open the same thing.
NotificationTarget? notificationTarget({
  required String? type,
  required Map<String, String> data,
  required String? role,
  required String uid,
}) {
  switch (type) {
    // Both lead to the conversation; a match with no messages opens an empty
    // thread, which is exactly where "say hello" belongs. The name and photo
    // come with a push, for the header to show at once; ChatScreen then loads
    // the current ones.
    case 'match':
    case 'message':
      final matchId = data['matchId'] ?? '';
      final otherUid = data['otherUid'] ?? data['senderId'] ?? '';
      if (matchId.isEmpty || otherUid.isEmpty) return null;
      return NotificationTarget(
        '/${role ?? 'student'}/chat',
        extra: {
          'matchId': matchId,
          'otherUid': otherUid,
          'otherName': data['otherName'] ?? '',
          'otherAvatarUrl': data['otherPhoto'] ?? '',
          'awaitLatest': 'true',
        },
      );
    // Anonymous: the payload does not say who, so the deck is all there is.
    case 'interest':
      return NotificationTarget(roleHome(role), isHome: true);
    // A review is about YOUR profile — the public view is the only place
    // reviews are shown.
    case 'review':
      return NotificationTarget('/profile/$uid');
    default:
      return null;
  }
}
