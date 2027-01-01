const vm = require('node:vm');
const assert = require('node:assert/strict');
const {webcrypto,createHash} = require('node:crypto');
const code = require('node:fs').readFileSync('CocoaData/SponsorBlock.js','utf8');
const first = 'abcdef01234', second = '12345678901';
const loc = new URL('https://www.youtube.com/watch?v='+first);
const events = {}, calls = [];
class Video {
  constructor(){this.currentTime=10; this.duration=90;}
  matches(){return true;}
  closest(){return null;}
}
const video = new Video();
const submit = prefix => new Promise(resolve=>calls.push({prefix,resolve}));
const context = {
  location:loc, URL, TextEncoder, crypto:webcrypto, HTMLVideoElement:Video,
  window:{webkit:{messageHandlers:{segments:{postMessage:submit}}}},
  document:{addEventListener:(event,fn)=>events[event]=fn}
};
const tick=()=>events.timeupdate({target:video});
const wait=()=>new Promise(resolve=>setTimeout(resolve,10));
const rows=videoID=>JSON.stringify([{videoID,segments:[
  {category:'intro',actionType:'skip',segment:[0,88]},
  {category:'sponsor',actionType:'mute',segment:[0,30]},
  {category:'sponsor',actionType:'skip',segment:[5,25],videoDuration:200},
  {category:'sponsor',actionType:'skip',segment:[-1,60]},
  {category:'sponsor',actionType:'skip',segment:[5,15],videoDuration:90}
]}]);
(async()=>{
  vm.runInNewContext(code,{...context,location:new URL('https://notyoutube.com/watch?v='+first)});
  assert.equal(events.timeupdate,undefined);
  vm.runInNewContext(code,context);
  video.paused=true; tick(); assert.equal(calls.length,0);
  video.paused=false; tick(); tick();
  for(let i=0;!calls.length && i<100;i++)await wait();
  assert.equal(calls.length,1);
  assert.equal(calls[0].prefix,createHash('sha256').update(first).digest('hex').slice(0,4));
  loc.searchParams.set('v',second); events['yt-navigate-start'](); tick();
  calls[0].resolve(rows(first)); await wait(); tick(); assert.equal(video.currentTime,10);
  for(let i=0;calls.length<2 && i<100;i++)await wait();
  calls[1].resolve(rows(second)); await wait(); tick(); assert.equal(video.currentTime,15);
  video.currentTime=10; tick(); assert.equal(video.currentTime,10);
  loc.pathname='/shorts'; tick(); assert.equal(calls.length,2);
  console.log('SponsorBlock fixtures passed');
})().catch(e=>{console.error(e);process.exitCode=1});
