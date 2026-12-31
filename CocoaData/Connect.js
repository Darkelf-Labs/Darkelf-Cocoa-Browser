
        setTimeout(() => {
          try {
            const here = location.protocol;
            if (here !== 'file:' && here !== 'https:') return;

            const existing = document.querySelectorAll('meta[http-equiv="Content-Security-Policy"]');
            for (const m of existing) {
              if (m.content.includes("connect-src")) return;
            }

            const meta = document.createElement('meta');
            meta.httpEquiv = 'Content-Security-Policy';
            meta.content = "connect-src 'self' https: wss: https://*.googlevideo.com https://youtubei.googleapis.com https://*.youtube.com https://i.ytimg.com https://www.youtube.com;";
            (document.head || document.documentElement).prepend(meta);
            
          } catch (e) {
          }
        }, 100);
        