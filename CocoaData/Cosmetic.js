
        (function() {
            try {
                if (location.hostname === 'dw.com' || location.hostname.endsWith('.dw.com')) return;
                if (location.hostname === 'youtube.com' || location.hostname.endsWith('.youtube.com')) return;
                var css = `
                    iframe[src*="doubleclick.net"],
                    iframe[src*="googlesyndication.com"],
                    iframe[src*="amazon-adsystem.com"],
                    iframe[src*="taboola.com"],
                    iframe[src*="outbrain.com"] { display: none !important; }
                `;
                var style = document.createElement('style');
                style.type = 'text/css';
                style.textContent = css;
                (document.head || document.documentElement).appendChild(style);
            } catch(e) {
                console.error('[Darkelf] Fallback cosmetic CSS failed:', e);
            }
        })();
        