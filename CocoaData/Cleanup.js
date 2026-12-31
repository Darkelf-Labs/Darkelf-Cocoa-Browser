
        (function () {
          'use strict';
          var host = location.hostname.toLowerCase();
          // DW: do not run DOM ad-slot cleanup; preserve dynamic page layout.
          if (host === 'dw.com' || host.endsWith('.dw.com')) return;
          function report(event, stats) { /* Diagnostic reporting disabled. */ }
          try {
            if (window.__darkelfAdSlotCleanup) { report('already-initialized'); return; }
            var selector = [
              '[id^="div-gpt-ad-"]', '[id^="google_ads_iframe_"]',
              'ins.adsbygoogle', '[data-ad-slot][data-ad-client]',
              '[data-testid="ad-container"]', '[aria-label="Advertisement"]',
              '[data-testid="ad-slot"]'
            ].join(',');
            var meaningful = 'img,video,audio,canvas,object,embed,button,input,form,article,[role="button"]';
            // CNN's ad inventory uses different selectors from standard GPT slots.
            // These are site-specific and never applied to GameSpot or other sites.
            var cnnInventory = /(^|\.)cnn\.com$/.test(host);
            var cnnSelector = '.ad-slot, .container__ads.stack__ads, .zone__ads';
            function cnnEmptySlot(el) {
              if (!el || !el.isConnected || !(el instanceof HTMLElement)) return false;
              if (el.closest('[class*="ad-feedback"],[id*="ad-feedback"]')) return false;
              // Do not collapse video, articles, images, controls or anything
              // whose iframe content cannot be inspected safely.
              if (el.querySelector(meaningful + ',iframe')) return false;
              var text = (el.textContent || '').trim();
              if (text && !/^(advertisement|advertising|ad|sponsored)$/i.test(text)) return false;
              return true;
            }
            function collapseCnnSlot(el) {
              if (!cnnEmptySlot(el)) return false;
              // Collapse only the inventory element, not generic .stack or
              // .zone__outer containers used by legitimate CNN layout.
              el.style.setProperty('display', 'none', 'important');
              el.style.setProperty('min-height', '0', 'important');
              el.style.setProperty('height', '0', 'important');
              el.style.setProperty('margin', '0', 'important');
              el.style.setProperty('padding', '0', 'important');
              return true;
            }
            // CNN-only: collapse verified empty advertising layout shells.
            // Keep article/media/control descendants and populated iframes intact.
            var cnnWrapperSelector = '.stack__inner, .stack, .zone__outer';
            function cnnIsHidden(el) {
              if (!(el instanceof HTMLElement)) return false;
              var css = getComputedStyle(el);
              return css.display === 'none' || el.hidden ||
                     css.visibility === 'hidden' || css.visibility === 'collapse';
            }
            function cnnWrapperIsAdOnly(wrapper) {
              if (!wrapper || !wrapper.isConnected || !(wrapper instanceof HTMLElement)) return false;
              if (wrapper.closest('article,main,header,footer,nav,[role="button"],a')) return false;
              // An actually childless CNN zone is a confirmed blank reservation.
              // Never collapse a populated zone or one containing interactive media.
              if (wrapper.matches('.zone__outer') && !wrapper.children.length &&
                  !(wrapper.textContent || '').trim() &&
                  !wrapper.getAttribute('aria-label')) return true;
              // Require a real CNN ad-inventory descendant for stack wrappers.
              if (!wrapper.matches('.stack,.stack__inner') ||
                  !wrapper.querySelector(cnnSelector)) return false;
              function inert(node, depth) {
                if (depth > 24) return false;
                if (node.nodeType === 3) return !(node.nodeValue || '').trim();
                if (node.nodeType !== 1) return true;
                var el = node;
                if (!(el instanceof HTMLElement)) return false;
                if (cnnIsHidden(el)) return true;
                if (el.matches('img,video,audio,canvas,iframe,object,embed,button,input,form,article,a,svg,[role="button"], [contenteditable="true"]')) return false;
                if ((el.getAttribute('aria-label') || '').trim()) return false;
                if (el.matches(cnnSelector)) return cnnEmptySlot(el);
                // CNN ad placeholders can contain otherwise empty divs with
                // layout-specific classes. Check contents, not exact class names.
                for (var i = 0; i < el.childNodes.length; i++) {
                  if (!inert(el.childNodes[i], depth + 1)) return false;
                }
                return true;
              }
              return inert(wrapper, 0);
            }
            function collapseCnnWrapper(el) {
              if (!cnnWrapperIsAdOnly(el)) return false;
              el.style.setProperty('display', 'none', 'important');
              el.style.setProperty('min-height', '0', 'important');
              el.style.setProperty('height', '0', 'important');
              el.style.setProperty('margin', '0', 'important');
              el.style.setProperty('padding', '0', 'important');
              return true;
            }
            // Read-only DOM geometry sampling for CNN/GameSpot, limited to six
            // snapshots per document. No text, URLs, cookies or HTML collected.
            var domSnapshots = 0;
            var lastDomSnapshot = 0;
            function finiteNumber(value, fallback) {
              var n = Number(value);
              return Number.isFinite(n) ? Math.round(n) : fallback;
            }
            function inspectLayout() {
              if (!diagnostic || !document.body || domSnapshots >= 6) return;
              var now = Date.now();
              if (now - lastDomSnapshot < 4500) return;
              lastDomSnapshot = now;
              domSnapshots++;
              var emptySlots = [], adSlots = [];
              var nodes = document.querySelectorAll('div,section,aside,ins,iframe');
              // Sample two categories independently so ad-feedback widgets cannot
              // crowd out the empty spaces we're trying to investigate.
              for (var k = 0; k < nodes.length; k++) {
                if (emptySlots.length >= 12 && adSlots.length >= 8) break;
                var node = nodes[k];
                if (!(node instanceof HTMLElement)) continue;
                var css = getComputedStyle(node);
                if (css.display === 'none' || css.visibility === 'hidden' ||
                    css.visibility === 'collapse' || Number(css.opacity) === 0) continue;
                if (node.closest('[hidden],[aria-hidden="true"],dialog:not([open]),' +
                                 '[class*="ad-feedback"],[id*="ad-feedback"]')) continue;
                var ancestor = node.parentElement, invisible = false, depth = 0;
                while (ancestor && depth++ < 20) {
                  var acss = getComputedStyle(ancestor);
                  if (acss.display === 'none' || acss.visibility === 'hidden' ||
                      acss.visibility === 'collapse' || Number(acss.opacity) === 0 ||
                      ancestor.hidden || ancestor.getAttribute('aria-hidden') === 'true') {
                    invisible = true; break;
                  }
                  ancestor = ancestor.parentElement;
                }
                if (invisible) continue;
                var rect = node.getBoundingClientRect();
                // Privacy/fingerprinting protection can modify DOMRect geometry.
                // Prefer finite rect values, otherwise record layout offsets.
                var w = finiteNumber(rect.width, finiteNumber(node.offsetWidth, null));
                var h = finiteNumber(rect.height, finiteNumber(node.offsetHeight, null));
                var x = finiteNumber(rect.x, finiteNumber(node.offsetLeft, null));
                var y = finiteNumber(rect.y, finiteNumber(node.offsetTop, null));
                if (w === null || h === null || w < 180 || h < 80 || h > 1100) continue;
                if (y !== null && y < -1200) continue;
                var id = (node.id || '').slice(0, 90);
                var cls = (typeof node.className === 'string' ? node.className : '').slice(0, 140);
                var aria = (node.getAttribute('aria-label') || '').slice(0, 90);
                var testid = (node.getAttribute('data-testid') || '').slice(0, 90);
                var hint = (id + ' ' + cls + ' ' + aria + ' ' + testid).toLowerCase();
                var adHint = /(?:^|[^a-z])(ad|ads|advert|sponsor|promo|banner|gpt|dfp)(?:[^a-z]|$)/.test(hint);
                var hasMedia = !!node.querySelector('img,video,canvas,article,form,button');
                var textLength = (node.innerText || '').trim().length;
                var mostlyEmpty = textLength <= 8 && !hasMedia && h >= 140;
                if (!adHint && !mostlyEmpty) continue;
                var sample = {
                  tag:node.tagName.toLowerCase(), id:id, cls:cls,
                  aria:aria, testid:testid, x:x, y:y, w:w, h:h,
                  display:css.display, visibility:css.visibility,
                  minHeight:css.minHeight, position:css.position,
                  children:node.children.length, textLength:textLength,
                  hasMedia:hasMedia, adHint:adHint,
                  geometryFallback:!Number.isFinite(Number(rect.width)) ||
                                   !Number.isFinite(Number(rect.height))
                };
                if (mostlyEmpty && emptySlots.length < 12) emptySlots.push(sample);
                if (adHint && adSlots.length < 8) adSlots.push(sample);
              }
              report('dom-snapshot', {
                candidates:emptySlots.length + adSlots.length,
                emptyCandidates:emptySlots.length, adCandidates:adSlots.length,
                sample:{empty:emptySlots, advertising:adSlots}
              });
            }
            function inspect() {
              if (!document.body) { report('no-body'); return; }
              try { inspectLayout(); } catch (_) { report('dom-snapshot-error', {errors:1}); }
              var elements = document.querySelectorAll(selector);
              var stats = {matched:elements.length,hidden:0,meaningful:0,text:0,iframe:0,unknown:0,populated:0,errors:0};
              for (var i = 0; i < elements.length; i++) {
                try {
                  var el = elements[i];
                  if (!(el instanceof HTMLElement) || !el.isConnected) continue;
                  if (el.querySelector(meaningful)) { stats.meaningful++; continue; }
                  var text = (el.textContent || '').trim();
                  if (text && !/^(advertisement|advertising|ad|sponsored)$/i.test(text)) { stats.text++; continue; }
                  var frames = el.querySelectorAll('iframe');
                  if (frames.length) {
                    stats.iframe++;
                    var unknown = false, populated = false;
                    for (var j = 0; j < frames.length; j++) {
                      try {
                        var doc = frames[j].contentDocument;
                        if (!doc) { unknown = true; break; }
                        var body = doc.body;
                        if (body && (body.textContent || '').trim()) populated = true;
                      } catch (ignored) { unknown = true; break; }
                    }
                    if (unknown) stats.unknown++;
                    if (populated) stats.populated++;
                    if (unknown || populated) continue;
                  }
                  el.style.setProperty('display', 'none', 'important');
                  el.style.setProperty('min-height', '0', 'important');
                  el.style.setProperty('margin', '0', 'important');
                  el.style.setProperty('padding', '0', 'important');
                  stats.hidden++;
                } catch (_) { stats.errors++; }
              }
              // GameSpot: collapse only empty advertising reservations.
              // The GPT child may already be hidden by WebKit CSS rules, so
              // inspect the parent shell rather than relying on visible iframe nodes.
              if (/(^|\.)gamespot\.com$/.test(host)) {
                var gsCandidates = document.querySelectorAll(
                  '[class*="ad-container"], [class*="adContainer"], [class*="ad-slot"], ' +
                  '[class*="adSlot"], [class*="ad-wrapper"], [class*="adWrapper"], ' +
                  '[data-testid*="ad-"], [aria-label="Advertisement"]');
                for (var gi = 0; gi < gsCandidates.length; gi++) {
                  var gs = gsCandidates[gi];
                  if (!(gs instanceof HTMLElement) || !gs.isConnected) continue;
                  if (gs.closest('article,nav,footer,[role="dialog"]')) continue;
                  var gsText = (gs.textContent || '').trim();
                  if (gsText && !/^(advertisement|advertising|ad|sponsored)$/i.test(gsText)) continue;
                  if (gs.querySelector('img,video,audio,canvas,button,input,form,article,a[href]')) continue;
                  // A live iframe can contain inaccessible paid or editorial media.
                  var gsFrames = gs.querySelectorAll('iframe');
                  var gsUnsafe = false;
                  for (var gf = 0; gf < gsFrames.length; gf++) {
                    var f = gsFrames[gf];
                    if (getComputedStyle(f).display !== 'none' &&
                        f.getBoundingClientRect().height > 1) { gsUnsafe = true; break; }
                  }
                  if (gsUnsafe) continue;
                  gs.style.setProperty('display', 'none', 'important');
                  gs.style.setProperty('height', '0', 'important');
                  gs.style.setProperty('min-height', '0', 'important');
                  gs.style.setProperty('margin', '0', 'important');
                  gs.style.setProperty('padding', '0', 'important');
                }
              }
              if (cnnInventory) {
                var cnnSlots = document.querySelectorAll(cnnSelector);
                stats.cnnMatched = cnnSlots.length;
                stats.cnnHidden = 0;
                // A parent may contain only a nested .ad-slot. Evaluate
                // children first and re-check content before each collapse.
                var ordered = Array.prototype.slice.call(cnnSlots);
                ordered.sort(function (a, b) {
                  var da = 0, db = 0, n;
                  for (n = a; n; n = n.parentElement) da++;
                  for (n = b; n; n = n.parentElement) db++;
                  return db - da;
                });
                for (var c = 0; c < ordered.length; c++) {
                  try {
                    if (collapseCnnSlot(ordered[c])) stats.cnnHidden++;
                  } catch (_) { stats.errors++; }
                }
                var wrappers = Array.prototype.slice.call(document.querySelectorAll(cnnWrapperSelector));
                stats.cnnWrapperMatched = wrappers.length;
                stats.cnnWrapperHidden = 0;
                wrappers.sort(function (a, b) {
                  var da = 0, db = 0, n;
                  for (n = a; n; n = n.parentElement) da++;
                  for (n = b; n; n = n.parentElement) db++;
                  return db - da;
                });
                for (var w = 0; w < wrappers.length; w++) {
                  try {
                    if (collapseCnnWrapper(wrappers[w])) stats.cnnWrapperHidden++;
                  } catch (_) { stats.errors++; }
                }
              }
              report('inspect', stats);
            }
            var scheduled = false;
            function schedule() {
              if (scheduled) return;
              scheduled = true;
              setTimeout(function () {
                scheduled = false;
                try { inspect(); } catch (_) { report('inspect-exception', {errors:1}); }
              }, 250);
            }
            if (document.readyState === 'loading') {
              document.addEventListener('DOMContentLoaded', schedule, {once: true});
            } else { schedule(); }
            window.addEventListener('load', schedule);
            window.addEventListener('pageshow', schedule);
            var observer = null;
            if (document.documentElement) {
              observer = new MutationObserver(schedule);
              observer.observe(document.documentElement, {
                childList: true, subtree: true,
                attributes: true, attributeFilter: ['class', 'style', 'data-ad-slot']
              });
            }
            var periodic = setInterval(function () {
              if (document.visibilityState !== 'hidden') schedule();
            }, 4000);
            window.addEventListener('pagehide', function () {
              clearInterval(periodic);
              if (observer) observer.disconnect();
            }, {once: true});
            window.__darkelfAdSlotCleanup = true;
            report('initialized');
          } catch (_) { report('initialization-exception', {errors:1}); }
        })();
        