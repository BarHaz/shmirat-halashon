// Store images: feature graphic (1024x500) and phone screenshots (1080x1920), taken from the real app page.
const {chromium}=require('playwright'),path=require('path'),R=path.resolve(__dirname,'..'),fs=require('fs');(async()=>{const b=await chromium.launch(),T=fs.mkdtempSync('/tmp/st');
const raw=async(n,scheme,day,f)=>{const p=await b.newPage({viewport:{width:360,height:720},deviceScaleFactor:3,locale:'he-IL',colorScheme:scheme});await p.addInitScript(d=>{const D=Date;window.Date=class extends D{constructor(...a){a.length?super(...a):super(new D(2026,11,d,7,30).getTime())}}},day);
 await p.goto('file://'+R+'/app/assets/index.html');await p.evaluate(()=>{P.start()});await f(p);await p.waitForTimeout(1800);await p.screenshot({path:`${T}/${n}.png`});await p.close()};
const go=(p,i)=>p.evaluate(i=>{P.continueFrom(i);showToday()},i);
await raw('1','light',20,p=>go(p,0));
await raw('2','light',22,p=>go(p,59));
await raw('3','light',21,async p=>{await go(p,25);await p.click('details.page summary');await p.evaluate(()=>scrollTo(0,document.querySelector('details.page').offsetTop-40))});
await raw('4','light',21,async p=>{await p.click('[data-v=book]');await p.click('[data-k=L5]')});
await raw('5','dark',23,p=>go(p,24));
await raw('6','light',24,async p=>{await p.click('[data-v=tools]');for(const i of [0,1,2])await p.click(`[data-t="${i}"]`)});
await raw('7','light',24,async p=>{await p.click('[data-v=set]')});
const font=w=>`@font-face{font-family:F;font-weight:${w};src:url(file://${R}/web/noto/package/files/noto-serif-hebrew-hebrew-${w}-normal.woff2)}`;
const css=`<style>${font(500)}${font(700)}${font(900)}*{box-sizing:border-box}body{margin:0;direction:rtl;font-family:F;color:#F3D999;background:radial-gradient(75% 34% at 50% 0,#8A5E35,transparent),linear-gradient(#3A332B,#222726 45%,#191C1B);overflow:hidden}`;
const cap=['הלכה אחת בכל בוקר','בלשון פשוטה וברורה','לשון החפץ חיים, מנוקדת','הספר כולו, לפי כללים','כריכה אחרת לכל יום','לפני שמספרים, בודקים','אתם בוחרים את השעה'];
const page=async(html,w,h,out)=>{const f=`${T}/p.html`;fs.writeFileSync(f,'<!doctype html><meta charset=utf-8>'+html);const p=await b.newPage({viewport:{width:w,height:h}});await p.goto('file://'+f);await p.waitForTimeout(400);await p.screenshot({path:out});await p.close()};
for(let i=0;i<7;i++)await page(`${css}h1{margin:0;height:250px;display:grid;place-items:center;font-weight:900;font-size:84px}img{display:block;margin:0 auto;width:835px;height:1670px;border-radius:44px 44px 0 0;box-shadow:0 0 0 5px #6E5432,0 0 90px rgba(255,190,110,.28)}</style><h1>${cap[i]}</h1><img src="${i+1}.png">`,1080,1920,`${__dirname}/screenshot-${i+1}.png`);
await page(`${css}body{height:500px;display:flex;align-items:center;padding:0 72px;gap:60px}.l{position:absolute;inset:0 0 auto;height:4px;background:#FFF4DA;box-shadow:0 2px 16px 5px rgba(255,197,120,.85),0 12px 60px 20px rgba(240,154,74,.4)}img{width:300px;height:300px;border-radius:66px;box-shadow:0 14px 40px rgba(0,0,0,.55)}h1{margin:0;font-weight:900;font-size:104px;line-height:1.05}p{margin:18px 0 0;font-weight:500;font-size:42px;color:#EBDDC3}</style><div class=l></div><img src="file://${R}/store/icon-512.png"><div><h1>שמירת הלשון</h1><p>הלכה אחת בכל בוקר, לפי הספר חפץ חיים</p></div>`,1024,500,__dirname+'/feature-1024x500.png');
await b.close()})()
