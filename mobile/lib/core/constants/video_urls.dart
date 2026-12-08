/// Video hosts we accept — mirrors `functions/src/shared/videoUrls.ts`, which
/// is the real gate. Checking here too just lets the form say what's wrong
/// before a round trip, instead of surfacing a server error.
const _kAllowedVideoHosts = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'youtu.be',
  'vimeo.com',
  'www.vimeo.com',
  'player.vimeo.com',
};

bool isAllowedVideoUrl(String raw) {
  final uri = Uri.tryParse(raw.trim());
  return uri != null &&
      uri.scheme == 'https' &&
      _kAllowedVideoHosts.contains(uri.host);
}
