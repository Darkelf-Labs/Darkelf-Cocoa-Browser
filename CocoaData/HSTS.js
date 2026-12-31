
        (() => {
          try {
            const here = location.protocol;
            if (here !== 'file:' && here !== 'https:') return;

            if (document.querySelector('meta[http-equiv="Strict-Transport-Security"]')) return;

            const meta = document.createElement('meta');
            meta.httpEquiv = 'Strict-Transport-Security';
            meta.content = 'max-age=63072000; includeSubDomains; preload';
            (document.head || document.documentElement).prepend(meta);
          } catch (e) {
          }
        })();
        