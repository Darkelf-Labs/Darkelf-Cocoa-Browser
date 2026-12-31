
        (() => {
          const host = location.hostname.toLowerCase();
          if (host !== 'cnn.com' && !host.endsWith('.cnn.com')) return;

          // One Tap uses a floating Google Identity Services iframe. Remove
          // only the automatic prompt containers; leave ordinary login buttons.
          const selectors = [
            '#credential_picker_container',
            '#google-one-tap-popup-container',
            'iframe[src*="accounts.google.com/gsi/iframe"]',
            'iframe[src*="accounts.google.com/gsi/button"] + #credential_picker_container'
          ];
          const clean = () => {
            for (const selector of selectors) {
              for (const node of document.querySelectorAll(selector)) {
                if (node.matches('iframe[src*="/gsi/iframe"]') ||
                    node.id === 'credential_picker_container' ||
                    node.id === 'google-one-tap-popup-container') {
                  node.remove();
                }
              }
            }
          };
          const observer = new MutationObserver(clean);
          const start = () => {
            if (!document.documentElement) return;
            observer.observe(document.documentElement, {childList: true, subtree: true});
            clean();
          };
          if (document.documentElement) start();
          else document.addEventListener('DOMContentLoaded', start, {once: true});
        })();
        