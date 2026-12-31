
        (function() {

            if (!window.__darkelf_pq_seed_hex) return;

            function hex32(s) {
                return parseInt(s, 16) >>> 0;
            }

            const HEX = window.__darkelf_pq_seed_hex;

            const SEED_A = hex32(HEX.slice(0, 8));
            const SEED_B = hex32(HEX.slice(8, 16));

            const TAB_SEED = (SEED_A ^ SEED_B) >>> 0;

            function hash(n) {
                n = (n ^ 0x9E3779B1) + (n << 6);
                n ^= n >>> 11;
                n += n << 3;
                n ^= n >>> 15;
                return n >>> 0;
            }

            // ----------------------------
            // ORIGIN (iframe-safe)
            // ----------------------------
            let origin = location.origin || "";

            try {
                if (window.top && window.top.location && window.top.location.origin) {
                    origin = window.top.location.origin;
                }
            } catch (e) {}

            let originHash = 0;
            for (let i = 0; i < origin.length; i++) {
                originHash = (originHash * 31 + origin.charCodeAt(i)) >>> 0;
            }

            const SITE_SEED = hash(TAB_SEED ^ originHash);

            function noise(x, y) {
                return ((x * 13 + y * 17 + SITE_SEED) % 5) - 2;
            }

            const origGetImageData = CanvasRenderingContext2D.prototype.getImageData;

            CanvasRenderingContext2D.prototype.getImageData = function(x, y, w, h) {
                const data = origGetImageData.call(this, x, y, w, h);

                for (let i = 0; i < data.data.length; i += 4) {
                    const px = (i / 4) % w;
                    const py = Math.floor((i / 4) / w);

                    const n = noise(px, py);

                    data.data[i]     = (data.data[i] + n) & 255;
                    data.data[i + 1] = (data.data[i + 1] + n) & 255;
                    data.data[i + 2] = (data.data[i + 2] + n) & 255;
                }

                return data;
            };

            const origToDataURL = HTMLCanvasElement.prototype.toDataURL;

            HTMLCanvasElement.prototype.toDataURL = function() {

                const ctx = this.getContext("2d");

                if (ctx) {
                    const w = this.width || 1;
                    const h = this.height || 1;

                    const shiftX = SITE_SEED % w;
                    const shiftY = (SITE_SEED >>> 3) % h;

                    ctx.fillStyle = "rgba(0,0,0,0.001)";
                    ctx.fillRect(shiftX, shiftY, 1, 1);
                }

                return origToDataURL.apply(this, arguments);
            };

        })();
        