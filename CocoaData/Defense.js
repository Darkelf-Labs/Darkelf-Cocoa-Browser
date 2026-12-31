
(function(){

    // Verification compatibility:
    // Do not perturb browser APIs inside third-party challenge frames.
    // The protected first-party page keeps Darkelf defenses enabled.
    try {
        const h = String(location.hostname || "").toLowerCase();
        const p = String(location.pathname || "");
        const challengeHost =
            h === "challenges.cloudflare.com" ||
            h === "hcaptcha.com" ||
            h.endsWith(".hcaptcha.com") ||
            h === "www.google.com" ||
            h === "www.gstatic.com";
        const challengePath =
            p.startsWith("/cdn-cgi/challenge-platform/") ||
            p.startsWith("/cdn-cgi/turnstile/") ||
            p.startsWith("/cdn-cgi/challenge/") ||
            p.startsWith("/recaptcha/");
        if (challengeHost || challengePath) {
            return;
        }
    } catch (e) {}

    // ============================================================
    // 🚫 WEBRTC HARD BLOCK (ALWAYS RUN FIRST)
    // ============================================================

    (function(){

        const block = () => { throw new Error("WebRTC blocked"); };

        try {
            Object.defineProperty(window, "RTCPeerConnection", {
                get: () => undefined,
                configurable: true
            });
        } catch(e){}

        try {
            Object.defineProperty(window, "webkitRTCPeerConnection", {
                get: () => undefined,
                configurable: true
            });
        } catch(e){}

        try {
            Object.defineProperty(window, "mozRTCPeerConnection", {
                get: () => undefined,
                configurable: true
            });
        } catch(e){}

        try { delete window.RTCIceCandidate; } catch(e){}
        try { delete window.RTCSessionDescription; } catch(e){}

        try {
            if (navigator.mediaDevices) {
                navigator.mediaDevices.getUserMedia = block;
                navigator.mediaDevices.enumerateDevices = async () => [];
            }
        } catch(e){}

        try { navigator.getUserMedia = block; } catch(e){}

    })();
    
    // ============================================================
    // 🌐 TIMEZONE / LOCALE DEFENSE
    // ============================================================

    try {

        const _resolvedOptions = Intl.DateTimeFormat.prototype.resolvedOptions;

        Object.defineProperty(Intl.DateTimeFormat.prototype, 'resolvedOptions', {
            value: function () {
                const opts = _resolvedOptions.call(this);

                opts.timeZone = "UTC";
                opts.locale = "en-US";

                return opts;
            },
            configurable: true
        });

        Object.defineProperty(Date.prototype, 'getTimezoneOffset', {
            value: function () {
                return 0;
            },
            configurable: true
        });

    } catch (e) {}


    // ============================================================
    // ⚡ PERFORMANCE DEFENSE
    // ============================================================

    (function() {
      if (window.performance && window.performance.now) {
        const realNow = window.performance.now.bind(window.performance);
        window.performance.now = function() {
          return realNow() + (Math.random() * 15 - 7);
        };
      }

      if (window.performance && window.performance.timing) {
        for (let k in window.performance.timing) {
          try {
            if (typeof window.performance.timing[k] === "number") {
              window.performance.timing[k] =
                window.performance.timing[k] + Math.floor(Math.random() * 15 - 7);
            }
          } catch(e){}
        }
      }
    })();


    // ============================================================
    // 🔋 BATTERY DEFENSE
    // ============================================================

    if ("getBattery" in navigator) {
      navigator.getBattery = function() {
        return Promise.resolve({
          charging: true,
          chargingTime: 0,
          dischargingTime: Infinity,
          level: 1,
          addEventListener: function(){},
          removeEventListener: function(){},
          onchargingchange: null,
          onlevelchange: null
        });
      };
    }

    // ============================================================
    // 🔐 PQ SEED REQUIRED BELOW
    // ============================================================

    let ROOT_HEX = window.__darkelf_pq_seed_hex || "deadbeefdeadbeefdeadbeefdeadbeef";

    // 🔥 DARKELF GROUP BUCKET (SYNC WITH UA)
    let __darkelf_bucket = 0;

    try {
        __darkelf_bucket = parseInt(ROOT_HEX.slice(0, 8), 16) % 32;
    } catch(e){}

    function hex32(s){ return parseInt(s,16)>>>0; }

    const ROOT0 = hex32(ROOT_HEX.slice(0,8));
    const ROOT1 = hex32(ROOT_HEX.slice(8,16));
    const ROOT2 = hex32(ROOT_HEX.slice(16,24));
    const ROOT3 = hex32(ROOT_HEX.slice(24,32));

    function mix4(x,a,b,c,d){
        x=(x^a)>>>0; x=Math.imul(x,0x9e3779b1)>>>0;
        x=(x^b)>>>0; x=Math.imul(x,0x85ebca6b)>>>0;
        x=(x^c)>>>0; x=Math.imul(x,0xc2b2ae35)>>>0;
        x=(x^d)>>>0; x=Math.imul(x,0x27d4eb2f)>>>0;
        x^=x>>>15; x^=x>>>13;
        return x>>>0;
    }

    function derive(a,b,c,d){
        return [(ROOT0^a)>>>0,(ROOT1^b)>>>0,(ROOT2^c)>>>0,(ROOT3^d)>>>0];
    }

    const CANVAS_SEED = derive(1,2,3,4);
    const FONT_SEED   = derive(5,6,7,8);
    const WEBGL_SEED  = derive(9,10,11,12);
    const AUDIO_SEED  = derive(13,14,15,16);

    function mixCanvas(x){return mix4(x,...CANVAS_SEED);}
    function mixFont(x){return mix4(x,...FONT_SEED);}
    function mixWebGL(x){return mix4(x,...WEBGL_SEED);}
    function mixAudio(x){return mix4(x,...AUDIO_SEED);}

    // ============================================================
    // 🌍 ORIGIN ENTROPY
    // ============================================================

    let origin = location.origin||"";
    try{origin=window.top.location.origin||origin;}catch(e){}

    let originHash=0;
    for(let i=0;i<origin.length;i++){
        originHash=(originHash*31+origin.charCodeAt(i))>>>0;
    }

    const FONT_SITE = mixFont(originHash);
    const WEBGL_SITE = mixWebGL(originHash);

    // ============================================================
    // 🎯 CANVAS
    // ============================================================

    (function(){

        function noise(i){
            return ((mixCanvas(i^(i*31))%8)-4);
        }

        function apply(img){
            const d=img.data;
            for(let i=0;i<d.length;i++){
                d[i]=Math.max(0,Math.min(255,d[i]+noise(i)));
            }
        }

        function clone(ctx,src){
            const c=ctx.createImageData(src.width,src.height);
            c.data.set(src.data);
            return c;
        }

        const origToDataURL=HTMLCanvasElement.prototype.toDataURL;

        HTMLCanvasElement.prototype.toDataURL=function(){
            try{
                const ctx=this.getContext("2d");
                if(ctx){
                    const w=this.width,h=this.height;
                    const orig=ctx.getImageData(0,0,w,h);
                    const mod=clone(ctx,orig);
                    apply(mod);
                    ctx.putImageData(mod,0,0);
                    const r=origToDataURL.apply(this,arguments);
                    ctx.putImageData(orig,0,0);
                    return r;
                }
            }catch(e){}
            return origToDataURL.apply(this,arguments);
        };

        const origGetImageData=CanvasRenderingContext2D.prototype.getImageData;
        CanvasRenderingContext2D.prototype.getImageData=function(x,y,w,h){
            const img=origGetImageData.call(this,x,y,w,h);
            apply(img);
            return img;
        };

    })();

    // ============================================================
    // 🔤 FONT
    // ============================================================

    function fontSeed(text){
        if(!text||!text.length) return FONT_SITE;
        return (
            text.length*131 ^
            text.charCodeAt(0)*17 ^
            text.charCodeAt(text.length-1)*31 ^
            FONT_SITE
        )>>>0;
    }

    const origMeasure=CanvasRenderingContext2D.prototype.measureText;
    CanvasRenderingContext2D.prototype.measureText=function(t){
        const r=origMeasure.apply(this,arguments);
        if(typeof t==="string"&&t.length){
            const m=mixFont(fontSeed(t));
            r.width+=((m%1000)/1000-0.5)*1.2;
        }
        return r;
    };

    // Layout geometry spoofing can break JS-driven sticky/responsive headers.
    // CNN receives native DOM geometry while the rest of the font defense
    // (including measureText noise) remains enabled.
    const __darkelf_native_layout_geometry =
        /(^|\\.)cnn\\.com$/i.test(String(location.hostname || ""));

    if (!__darkelf_native_layout_geometry) {
        const ow=Object.getOwnPropertyDescriptor(HTMLElement.prototype,"offsetWidth");
        const oh=Object.getOwnPropertyDescriptor(HTMLElement.prototype,"offsetHeight");

        if (ow && ow.get) {
            Object.defineProperty(HTMLElement.prototype,"offsetWidth",{get(){
                const w=ow.get.call(this);
                const t=this.textContent||"";
                return t? w+((mixFont(fontSeed(t))%5)-2):w;
            }});
        }

        if (oh && oh.get) {
            Object.defineProperty(HTMLElement.prototype,"offsetHeight",{get(){
                const h=oh.get.call(this);
                const t=this.textContent||"";
                return t? h+((mixFont(fontSeed(t)^0x9e3779b1)%5)-2):h;
            }});
        }

        const origRect=Element.prototype.getBoundingClientRect;
        Element.prototype.getBoundingClientRect=function(){
            const r=origRect.apply(this,arguments);
            const t=this.textContent||"";
            if(!t) return r;
            const m=mixFont(fontSeed(t)^0x85ebca6b);
            const dx=((m%5)-2)*0.25;
            const dy=(((m>>>3)%5)-2)*0.25;
            return {...r,x:r.x+dx,y:r.y+dy,left:r.left+dx,top:r.top+dy};
        };
    }

    // ============================================================
    // 🎯 WEBGL
    // ============================================================

    function patchGL(p){
        if(!p)return;

        const gp=p.getParameter;
        p.getParameter=function(x){
            const v=gp.apply(this,arguments);
            const m=mixWebGL(x^WEBGL_SITE);
            if(typeof v==="number") return v+((m%3)-1);
            if(typeof v==="string"&&m%2===0) return v+" ";
            return v;
        };

        const rp=p.readPixels;
        p.readPixels=function(x,y,w,h,f,t,pix){
            rp.apply(this,arguments);
            if(pix){
                for(let i=0;i<pix.length;i++){
                    pix[i]+=((mixWebGL(i^WEBGL_SITE)%3)-1);
                }
            }
        };
    }

    patchGL(WebGLRenderingContext&&WebGLRenderingContext.prototype);
    patchGL(WebGL2RenderingContext&&WebGL2RenderingContext.prototype);
    
    // ============================================================
    // 🚀 WEBGPU (SAFE HASH ROTATION — UNIFIED WITH PQ)
    // ============================================================

    (function(){

        if (!("gpu" in navigator)) return;

        // 🔒 derive WebGPU seed from existing root system
        const WEBGPU_SEED = derive(17,18,19,20);

        function mixWebGPU(x){
            return mix4(x, ...WEBGPU_SEED);
        }

        // 🌍 bind to origin (same pattern as WebGL)
        let origin = location.origin || "";
        try { origin = window.top.location.origin || origin; } catch(e){}

        let originHash = 0;
        for (let i = 0; i < origin.length; i++){
            originHash = (originHash * 31 + origin.charCodeAt(i)) >>> 0;
        }

        const WEBGPU_SITE = mixWebGPU(originHash);

        // --------------------------------------------------------
        // 🔧 PATCH navigator.gpu.requestAdapter
        // --------------------------------------------------------

        const origRequestAdapter = navigator.gpu.requestAdapter.bind(navigator.gpu);

        navigator.gpu.requestAdapter = async function(options){

            const adapter = await origRequestAdapter(options);
            if (!adapter) return adapter;

            return new Proxy(adapter, {

                get(target, prop){

                    // 🔒 Slight string perturbation (stable)
                    if (prop === "name"){
                        const base = target.name || "GPU";
                        const m = mixWebGPU(base.length ^ WEBGPU_SITE);
                        return (m % 2 === 0) ? base : base + " ";
                    }

                    // 🔒 Stable numeric perturbation
                    if (prop === "limits"){
                        const limits = target.limits;
                        return new Proxy(limits, {
                            get(lim, key){
                                const val = lim[key];
                                if (typeof val === "number"){
                                    return val + ((mixWebGPU(val ^ WEBGPU_SITE) % 3) - 1);
                                }
                                return val;
                            }
                        });
                    }

                    return target[prop];
                }
            });
        };

        // --------------------------------------------------------
        // 🔧 PATCH GPUDevice → buffer readback noise
        // --------------------------------------------------------

        const origRequestDevice = GPUAdapter.prototype.requestDevice;

        GPUAdapter.prototype.requestDevice = async function(){

            const device = await origRequestDevice.apply(this, arguments);
            if (!device) return device;

            const origCreateBuffer = device.createBuffer;

            device.createBuffer = function(desc){

                const buffer = origCreateBuffer.call(this, desc);

                const origMapAsync = buffer.mapAsync;

                buffer.mapAsync = async function(){

                    await origMapAsync.apply(this, arguments);

                    const origGetRange = this.getMappedRange;

                    this.getMappedRange = function(){

                        const raw = origGetRange.apply(this, arguments);
                        const view = new Uint8Array(raw);

                        // 🔒 deterministic low-noise injection
                        for (let i = 0; i < view.length; i++){
                            view[i] += ((mixWebGPU(i ^ WEBGPU_SITE) % 3) - 1);
                        }

                        return view;
                    };
                };

                return buffer;
            };

            return device;
        };

    })();
    
    // ============================================================
    // 🎯 AUDIO
    // ============================================================

    try{
        const orig=OfflineAudioContext.prototype.getChannelData;
        OfflineAudioContext.prototype.getChannelData=function(){
            const d=orig.apply(this,arguments);
            for(let i=0;i<d.length;i++){
                d[i]+=((mixAudio(i)%3)-1)*0.00001;
            }
            return d;
        };
    }catch(e){}

})();
