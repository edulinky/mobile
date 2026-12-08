// Video links are opened or embedded for OTHER users — a teacher's profile
// videos, an institution's job-card video. An arbitrary URL there is a phishing
// surface (a page dressed up as EduLinky asking for a password), so only these
// hosts are storable. Used by every function that saves a video link.
const ALLOWED_HOSTS = [
  "youtube.com",
  "www.youtube.com",
  "m.youtube.com",
  "youtu.be",
  "vimeo.com",
  "www.vimeo.com",
  "player.vimeo.com",
];

export const VIDEO_URL_ERROR = "Only https YouTube or Vimeo links are allowed.";

export function isAllowedVideoUrl(raw: string): boolean {
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    return false;
  }
  return url.protocol === "https:" && ALLOWED_HOSTS.includes(url.hostname);
}
