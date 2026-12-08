import 'package:flutter_test/flutter_test.dart';
import 'package:edulink/core/constants/video_urls.dart';

void main() {
  test('accepts https YouTube and Vimeo links', () {
    expect(isAllowedVideoUrl('https://www.youtube.com/watch?v=abc'), isTrue);
    expect(isAllowedVideoUrl('https://youtu.be/abc'), isTrue);
    expect(isAllowedVideoUrl('https://m.youtube.com/watch?v=abc'), isTrue);
    expect(isAllowedVideoUrl('https://vimeo.com/123'), isTrue);
    expect(isAllowedVideoUrl('  https://vimeo.com/123  '), isTrue);
  });

  test('rejects other hosts, lookalikes and non-https', () {
    expect(isAllowedVideoUrl('https://www.tiktok.com/@a/video/1'), isFalse);
    expect(isAllowedVideoUrl('http://www.youtube.com/watch?v=abc'), isFalse);
    expect(isAllowedVideoUrl('https://youtube.com.evil.example/x'), isFalse);
    expect(isAllowedVideoUrl('https://evil.example/?u=youtube.com'), isFalse);
    expect(isAllowedVideoUrl('javascript:alert(1)'), isFalse);
    expect(isAllowedVideoUrl('youtube.com/watch?v=abc'), isFalse);
  });
}
