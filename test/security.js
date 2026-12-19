// Tries to break out of the page: injected code, outside connections, and unescaped text.
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch(),p=await b.newPage();const net=[];p.on('request',r=>{if(!/^(file|data):/.test(r.url()))net.push(r.url())});
await p.goto('file://'+require('path').resolve(__dirname,'../app/assets/index.html'));
const r=await p.evaluate(async()=>{const o={};window.hit=0;const s=document.createElement('script');s.textContent='window.hit=1';document.body.append(s);o.injectedScriptBlocked=window.hit===0;
 document.body.insertAdjacentHTML('beforeend','<img src=x onerror="window.hit=2">');await new Promise(r=>setTimeout(r,200));o.injectedHandlerBlocked=window.hit===0;
 try{eval('1');o.evalBlocked=false}catch(e){o.evalBlocked=true}
 try{await fetch('https://example.com');o.fetchBlocked=false}catch(e){o.fetchBlocked=true}
 P.start();view='book';draw(true);$('#q').value='<img src=x onerror=hit=3>';$('#r').innerHTML=search($('#q').value);o.searchTextNotRendered=!document.querySelector('#r img');return o});
console.log(r,'outside requests:',net.length);await b.close();if(Object.values(r).includes(false)||net.length)process.exit(1)})()
