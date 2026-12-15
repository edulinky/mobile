import 'package:edulink/core/notifications/notification_target.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationTarget? _target(String? type,
        {Map<String, String> data = const {}, String role = 'teacher'}) =>
    notificationTarget(type: type, data: data, role: role, uid: 'me');

void main() {
  test('a message opens the conversation with its sender', () {
    final t = _target('message', data: {'matchId': 'm1', 'senderId': 'u2'})!;
    expect(t.route, '/teacher/chat');
    expect(t.extra, {
      'matchId': 'm1',
      'otherUid': 'u2',
      'otherName': '',
      'otherAvatarUrl': '',
      'awaitLatest': 'true',
    });
  });

  test('a match opens the conversation, in the role of the viewer', () {
    final t = _target('match',
        data: {'matchId': 'm1', 'otherUid': 'u2'}, role: 'student')!;
    expect(t.route, '/student/chat');
    expect(t.extra, {
      'matchId': 'm1',
      'otherUid': 'u2',
      'otherName': '',
      'otherAvatarUrl': '',
      'awaitLatest': 'true',
    });
  });

  test('the name and photo in a push reach the chat header', () {
    final t = _target('message', data: {
      'matchId': 'm1',
      'senderId': 'u2',
      'otherName': 'Anna',
      'otherPhoto': 'https://example.com/a.jpg',
    })!;
    expect(t.extra!['otherName'], 'Anna');
    expect(t.extra!['otherAvatarUrl'], 'https://example.com/a.jpg');
  });

  test('a message without its match goes nowhere', () {
    expect(_target('message', data: {'senderId': 'u2'}), isNull);
  });

  test('anonymous interest opens the deck', () {
    final t = _target('interest', role: 'student')!;
    expect(t.route, '/student/discover');
    expect(t.isHome, isTrue);
    expect(t.extra, isNull);
  });

  test('a review opens my own profile', () {
    expect(_target('review')!.route, '/profile/me');
  });

  test('other types have no screen of their own', () {
    expect(_target('job_application'), isNull);
    expect(_target(null), isNull);
  });
}
