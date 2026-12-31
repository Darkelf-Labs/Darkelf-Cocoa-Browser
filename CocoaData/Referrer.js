
        setTimeout(() => {
          try {
            const here = location.protocol;
            if (here !== 'file:' && here !== 'https:') return;

            if (document.querySelector('meta[name="referrer"]')) return;

            const meta = document.createElement('meta');
            meta.name = 'referrer';
            meta.content = 'strict-origin-when-cross-origin';
            (document.head || document.documentElement).prepend(meta);
            
          } catch (e) {
          }
        }, 100);
        