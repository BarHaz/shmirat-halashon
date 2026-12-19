const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const errs=[];
for(const scheme of ['light','dark']){const c=await b.newContext({viewport:{width:393,height:852},deviceScaleFactor:1,colorScheme:scheme,locale:'he-IL'});const p=await c.newPage();p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>m.type()==='error'&&errs.push(m.text()));
const O=process.argv[2]+'/'+scheme+'_';const go=n=>p.screenshot({path:O+n+'.png'});
await p.goto('file://'+require('path').resolve(__dirname,'..')+'/app/assets/index.html');await p.waitForTimeout(300);await go('1welcome');
await p.waitForTimeout(1700);await go('1welcome');await p.click('[data-a=start]');await p.waitForTimeout(1700);await go('2today');await p.click('details.page summary');await p.evaluate(()=>scrollTo(0,420));await go('3src');
await p.click('[data-v=book]');await p.click('[data-k=L9]');await go('4book');await p.fill('#q','סוד');await go('5search');
await p.click('[data-v=tools]');await p.click('[data-t="0"]');await go('6tools');await p.evaluate(()=>scrollTo(0,99999));await go('7tools');await p.click('[data-v=set]');await go('9set');
if(scheme==='light'){let worst=[];await p.click('[data-v=today]');for(let i=0;i<177;i++){const r=await p.evaluate(i=>{at=i;draw(true);const g=document.querySelector('.cover'),h=g.querySelector('h1');const pl=document.querySelector('.cover .ref').getBoundingClientRect().top;return{gap:pl-h.getBoundingClientRect().bottom,over:document.documentElement.scrollWidth>innerWidth,top:h.getBoundingClientRect().top-g.getBoundingClientRect().top,h:h.offsetHeight}},i);worst.push({i,...r})}
console.log('overflow',worst.filter(x=>x.over).length,'tallest',Math.max(...worst.map(x=>x.h)),'min gap to plate',Math.min(...worst.map(x=>x.gap)),'min top',Math.min(...worst.map(x=>x.top)));
await p.evaluate(()=>{at=99+12;draw(true)});await go('7long');
await p.setViewportSize({width:320,height:600});await go('8small');
console.log('back',await p.evaluate(()=>[goBack(),goBack()]))}
}console.log('errors',errs);await b.close()})()
