// Renders web/logo.html into the launcher icon layers, and the store icon (512x512).
const {chromium}=require('playwright'),path=require('path'),R=path.resolve(__dirname,'..');(async()=>{const b=await chromium.launch();
const shot=async(part,size,out)=>{const p=await b.newPage({viewport:{width:size,height:size}});p.on('pageerror',e=>console.log(e.message));await p.goto('file://'+R+'/web/logo.html#'+part);await p.waitForTimeout(250);await p.screenshot({path:out,omitBackground:true});await p.close()};
await shot('back',432,R+'/app/res/mipmap-xxxhdpi/ic_back.png');await shot('front',432,R+'/app/res/mipmap-xxxhdpi/ic_front.png');
for(const [d,s] of [['hdpi',72],['xhdpi',96],['xxhdpi',144],['xxxhdpi',192]])await shot('full',s,R+'/app/res/mipmap-'+d+'/ic_launcher.png');
await shot('full',1024,R+'/web/logo-1024.png');await shot('store',512,R+'/store/icon-512.png');await b.close()})()
