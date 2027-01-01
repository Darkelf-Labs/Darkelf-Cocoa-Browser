// Darkelf Cocoa 8.0.4. Top-level YouTube only. No network or storage access.
(() => {
  'use strict';
  if (window !== window.top || location.protocol !== 'https:' || location.port ||
      !['youtube.com', 'www.youtube.com', 'm.youtube.com'].includes(location.hostname) ||
      location.pathname.startsWith('/embed/')) return;

  // Locally authored uBO-style rules. Only these operations and top-level fields are allowed.
  const rules = [
    'youtube.com##+js(json-prune, adPlacements playerAds adSlots)',
    'youtube.com##+js(json-prune-fetch-response, adPlacements playerAds adSlots, propsToMatch:/youtubei/v1/player)'
  ];
  const ops = new Map();
  for (const line of rules) {
    const match = /^youtube[.]com##[+]js[(](json-prune(?:-fetch-response)?), ([a-zA-Z ]+)(?:, propsToMatch:([^,)]+))?[)]$/.exec(line);
    if (!match) continue;
    const [,name,fields,path] = match;
    if (name.endsWith('-response') && path !== '/youtubei/v1/player') continue;
    const keys = fields.split(' ').filter(k => ['adSlots','adPlacements','playerAds'].includes(k));
    ops.set(name,{keys,path});
  }
  const direct = ops.get('json-prune');
  const fetched = ops.get('json-prune-fetch-response');
  function filter(player, op) {
    if (player?.playabilityStatus?.status !== 'OK' ||
        typeof player.videoDetails?.videoId !== 'string' || !player.streamingData) return;
    if (player.videoDetails.isLive || player.videoDetails.isLiveContent || player.videoDetails.isUpcoming) return;
    for (const key of op.keys) {
      if (Array.isArray(player[key])) Reflect.deleteProperty(player, key);
    }
  }
  function process(value, op = direct) {
    try {
      filter(value, op);
      filter(value?.playerResponse, op);
    } catch { /* Return the original response when an unfamiliar shape is encountered. */ }
    return value;
  }

  // Initial inline player data is often assigned without a JSON.parse call.
  const key = 'ytInitialPlayerResponse';
  if (!Object.getOwnPropertyDescriptor(window, key)) {
    let current;
    Object.defineProperty(window, key, {
      configurable: true, enumerable: true,
      get() { return current; },
      set(value) { current = process(value); }
    });
  } else {
    process(window[key]);
  }
  const parse = JSON.parse;
  JSON.parse = function parsePlayer(text, reviver) {
    const value = Reflect.apply(parse, this, arguments);
    return typeof reviver === 'function' ? value : process(value);
  };
  const json = Response.prototype.json;
  Response.prototype.json = function readJSON() {
    const result = Reflect.apply(json, this, arguments);
    return this.url.split('?')[0] === location.origin + fetched?.path
      ? result.then(value => process(value, fetched)) : result;
  };
  function style() {
    if (!document.documentElement) return;
    const css = document.createElement('style');
    css.textContent = 'ytd-ad-slot-renderer,ytd-promoted-sparkles-web-renderer,' +
      'ytd-display-ad-renderer,ytd-in-feed-ad-layout-renderer,ytm-promoted-sparkles-web-renderer' +
      '{display:none!important}';
    document.documentElement.appendChild(css);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', style, {once:true});
  else style();
})();
