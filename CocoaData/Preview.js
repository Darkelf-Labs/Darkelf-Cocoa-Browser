(function(){
  if(window.__darkelfLinkPreviewInstalled)return;
  Object.defineProperty(window,"__darkelfLinkPreviewInstalled",{value:true});
  let previous="", last=0;
  function report(url){
    if(url===previous)return;
    const now=Date.now();
    previous=url;last=now;
    try{window.webkit.messageHandlers.darkelfLinkPreview.postMessage(url);}catch(_){}
  }
  function scan(e){
    let node=e.target;
    if(node && node.nodeType===3)node=node.parentElement;
    const a=node && node.closest && node.closest("a[href],area[href]");
    let href="";
    if(a){try{const u=new URL(a.href,location.href);
      if(["http:","https:","mailto:","tel:"].includes(u.protocol))href=u.href;
    }catch(_){}}
    report(href);
  }
  document.addEventListener("pointerover",scan,true);
  document.addEventListener("pointermove",scan,true);
  document.addEventListener("pointerout",e=>{if(!e.relatedTarget)report("");},true);
  document.addEventListener("pointerleave",()=>report(""),true);
  window.addEventListener("blur",()=>report(""));
  window.addEventListener("pagehide",()=>report(""));
})();