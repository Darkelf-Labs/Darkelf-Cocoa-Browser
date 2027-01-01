// Runs in an isolated WKContentWorld. No injected page code can call the native bridge.
(() => {
  'use strict';
  if (location.protocol !== 'https:' || location.port ||
      !['youtube.com','www.youtube.com','m.youtube.com'].includes(location.hostname)) return;
  let id = '', generation = 0, segments = [], requested = false;
  const videoID = () => {
    const v = new URL(location.href).searchParams.get('v') || '';
    return location.pathname === '/watch' && /^[A-Za-z0-9_-]{11}$/.test(v) ? v : '';
  };
  function reset(next) {
    id = next; generation++; segments = []; requested = false;
  }
  async function load(video, token) {
    try {
      const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(video));
      if (token !== generation || videoID() !== video) return;
      const prefix = Array.from(new Uint8Array(hash,0,2), b => b.toString(16).padStart(2,'0')).join('');
      const rows = JSON.parse(await window.webkit.messageHandlers.segments.postMessage(prefix));
      if (token !== generation || videoID() !== video || !Array.isArray(rows)) return;
      const items = rows.find(row => row?.videoID === video)?.segments;
      if (Array.isArray(items)) segments = items.filter(s =>
        s?.category === 'sponsor' && s.actionType === 'skip' &&
        Array.isArray(s.segment) && s.segment.length === 2 &&
        s.segment.every(Number.isFinite) && s.segment[0] >= 0 && s.segment[1] > s.segment[0]);
    } catch { /* Network and parsing errors leave normal playback intact. */ }
  }
  function tick({target:v}) {
    if (!(v instanceof HTMLVideoElement) || v.paused || v.seeking || !Number.isFinite(v.duration) ||
        v.duration <= 0 || !v.matches('#movie_player video.html5-main-video') ||
        v.closest('.ad-showing,.ad-interrupting,.ytp-live')) return;
    const next = videoID();
    if (id !== next) reset(next);
    if (!id) return;
    const owner = v.closest('ytd-watch-flexy[video-id]');
    if (owner && owner.getAttribute('video-id') !== id) return;
    if (!requested) { requested = true; void load(id, generation); return; }
    for (const s of segments) {
      const [start,end] = s.segment;
      if (end >= v.duration || end-start > v.duration * 0.9 ||
          (s.videoDuration > 0 && Math.abs(s.videoDuration-v.duration) > 2)) continue;
      if (start <= v.currentTime && v.currentTime < end) {
        segments = segments.filter(item => item !== s);
        v.currentTime = end;
        break;
      }
    }
  }
  document.addEventListener('yt-navigate-start', () => reset(''));
  document.addEventListener('timeupdate', tick, true);
})();
