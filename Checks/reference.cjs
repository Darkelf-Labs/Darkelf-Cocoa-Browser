const crypto=require("node:crypto"), assert=require("node:assert/strict")
const rows=require("../CocoaData/Vectors.json")
function hash(n,...parts){const h=crypto.createHash("sha3-"+n);for(const p of parts)h.update(p);return h.digest()}
const d=(...xs)=>hash(256,...xs), hex=b=>b.toString("hex")
let root=Buffer.from([...Array(32).keys()]),prev=Buffer.alloc(64),counter=0
const bucket=Buffer.from([0,d(root)[31]&31]),salt=root.subarray(0,16)
const canvas=()=>hex(d(root,bucket,prev.subarray(0,16)).subarray(0,16))
assert.equal(canvas(),"3f6598e37767513e3a5487a3de342619")
const urls=["https://example.org/a//b?z=1&a=2#f","https://other.example/","https://example.org/?a=3&&b=4","https://example.org/one/two?q=hello%20world"]
let checked=0
for(let step=1;step<=2502;step++){
 const u=new URL(urls[(step-1)%4]),host=u.hostname,path=u.pathname.replace(/\/+/g,"/")
 const text=u.origin+path+"?"+u.search.slice(1).split("&").filter(Boolean).sort().join("&")
 const n=Buffer.alloc(8); n.writeBigUInt64BE(BigInt(counter+=2))
 prev=hash(512,root,text,prev,n,salt)
 let fp="",alt=""
 if(d(root,host,path.slice(0,32))[0]&1){
  fp=hex(hash(512,root)).slice(0,64)
  if(!host.endsWith("example.org")){
   const m=d(root,host)[1]%3
   alt=m===1?fp.slice(0,8):hex(d(m===0?fp+host:host+fp)).slice(0,16)
  }
 }
 if(counter>5000){root=d(root);counter=0}
 const row=rows.find(r=>r.step===step)
 if(row){assert.deepEqual({step,chain:hex(prev),counter,canvas:canvas(),fp,alt},row);checked++}
}
assert.equal(checked,11)
console.log("11 checkpoints passed across 2502 events")
