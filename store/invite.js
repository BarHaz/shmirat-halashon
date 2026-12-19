// Square invitation picture for WhatsApp and Facebook.
const {chromium}=require('playwright'),path=require('path'),fs=require('fs'),R=path.resolve(__dirname,'..');(async()=>{
const font=w=>`@font-face{font-family:F;font-weight:${w};src:url(file://${R}/web/noto/package/files/noto-serif-hebrew-hebrew-${w}-normal.woff2)}`;
const h=`<!doctype html><meta charset=utf-8><style>${font(500)}${font(700)}${font(900)}*{box-sizing:border-box}
body{margin:0;width:1080px;height:1080px;direction:rtl;font-family:F,serif;color:#EBDDC3;background:radial-gradient(75% 34% at 50% 0,#8A5E35,transparent),linear-gradient(#3A332B,#222726 45%,#191C1B);overflow:hidden;position:relative}
.l{position:absolute;inset:0 0 auto;height:6px;background:#FFF4DA;box-shadow:0 2px 16px 5px rgba(255,197,120,.85),0 12px 60px 20px rgba(240,154,74,.4)}
.t{position:absolute;right:64px;top:84px;width:500px}h1{margin:0;font-weight:900;font-size:92px;line-height:1.1;color:#F3D999}
.s{margin:22px 0 0;font-weight:500;font-size:37px;line-height:1.4}.n{margin:44px 0 0;font-weight:700;font-size:42px;line-height:1.3;color:#F3D999}
ol{margin:20px 0 0;padding:0;list-style:none;font-weight:500;font-size:35px;line-height:1.3}li{display:flex;gap:18px;align-items:center;margin-top:16px}b{flex:none;width:54px;height:54px;border:2px solid #D8A95C;display:grid;place-items:center;color:#F3D999;font-weight:700;font-size:32px;padding-bottom:6px}
.b{position:absolute;right:64px;bottom:56px;font-weight:500;font-size:31px;color:#D8C5A0}
.p{position:absolute;left:40px;top:162px;width:454px;height:918px;overflow:hidden;border-radius:34px 34px 0 0;box-shadow:0 0 0 4px #6E5432,0 0 80px rgba(255,190,110,.3)}.p img{position:absolute;width:588px;left:-67px;top:-136px}</style>
<div class=l></div><div class=t><h1>שמירת הלשון</h1><p class=s>אפליקציה חינמית לזיכוי הרבים: הלכה אחת קצרה בכל בוקר</p><p class=n>מחפשים 12 אנשים שיעזרו לפרסם אותה לכולם</p><ol><li><b>1</b>מצטרפים לקבוצה<li><b>2</b>מתקינים מהחנות<li><b>3</b>משתמשים 14 ימים</ol></div>
<div class=b>לטלפוני אנדרואיד. הקישורים בהודעה.</div><div class=p><img src="file://${R}/store/screenshot-1.png"></div>`;
const b=await chromium.launch(),p=await b.newPage({viewport:{width:1080,height:1080}});fs.writeFileSync('/tmp/inv.html',h);await p.goto('file:///tmp/inv.html');await p.waitForTimeout(500);await p.screenshot({path:process.argv[2]});await b.close()})()
