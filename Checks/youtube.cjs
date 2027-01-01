const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = require('node:fs').readFileSync('CocoaData/YouTube.js', 'utf8');
function run(host, path = '/', frame = false) {
  const ctx = vm.createContext({
    location: {hostname:host, protocol:'https:', pathname:path, origin:'https://' + host},
    document: {readyState:'complete', createElement:()=>({}),
      documentElement:{appendChild(el){ctx.css = el.textContent;}}},
    frame
  });
  vm.runInContext(`window=globalThis; top=frame?{}:window; original=JSON.parse;
    class Response {async json(){return this.data}}
    globalThis.Response=Response;`,ctx);
  vm.runInContext(source, ctx);
  return ctx;
}
(async () => {
  for (const args of [['notyoutube.com'],['www.youtube.com.evil.org'],['music.youtube.com'],
      ['youtube.com','/embed/abc'],['www.youtube.com','/',true]]) {
    const c = run(...args);
    assert(vm.runInContext('original === JSON.parse', c));
    assert.equal(c.css, undefined);
  }
  const player = () => ({playabilityStatus:{status:'OK'},videoDetails:{videoId:'abc'},
    streamingData:{formats:[1]},playerAds:[1],adPlacements:[2],adSlots:[3]});
  for (const host of ['www.youtube.com','m.youtube.com','youtube.com']) {
    const c = run(host);
    assert.match(c.css,/ytd-ad-slot-renderer/);
    c.ytInitialPlayerResponse = player();
    const expected = player();
    for (const k of ['playerAds','adSlots','adPlacements']) delete expected[k];
    assert.deepEqual(c.ytInitialPlayerResponse,expected);
    c.raw = JSON.stringify({playerResponse:player()});
    assert.equal(vm.runInContext('JSON.stringify(JSON.parse(raw).playerResponse)', c),JSON.stringify(expected));
    assert.equal(vm.runInContext('JSON.stringify(JSON.parse(raw, (k,v)=>v))',c),c.raw);
    assert.throws(()=>vm.runInContext('JSON.parse("{")',c),/SyntaxError/);
    const live = player(); live.videoDetails.isLiveContent = true; c.ytInitialPlayerResponse = live;
    assert.deepEqual(live.playerAds,[1]);
    const r = new c.Response();
    r.url = c.location.origin+'/youtubei/v1/player?x=1';
    r.data = player();
    assert.deepEqual(await r.json(),expected);
    r.url = c.location.origin+'/other';
    r.data = player();
    assert.deepEqual(await r.json(),player());
    for (const obj of [{playerAds:[1]}, {...player(),playabilityStatus:{status:'LOGIN_REQUIRED'}},Object.freeze(player())]) {
      const before = JSON.stringify(obj);
      c.ytInitialPlayerResponse = obj;
      assert.equal(JSON.stringify(c.ytInitialPlayerResponse),before);
    }
  }
  console.log('YouTube fixture checks passed');
})().catch(err=>{console.error(err); process.exitCode=1;});
