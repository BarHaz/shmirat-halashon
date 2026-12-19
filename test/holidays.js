// Independent source of truth: the ICU Hebrew calendar in Node
const f=new Intl.DateTimeFormat("en-u-ca-hebrew",{day:"numeric",month:"long",timeZone:"UTC"});
const Y=new Set(["1 Tishri","2 Tishri","10 Tishri","15 Tishri","22 Tishri","15 Nisan","21 Nisan","6 Sivan"]),o=[];
for(let t=Date.UTC(2024,0,1);t<Date.UTC(2100,0,1);t+=864e5)if(Y.has(f.format(t))){const d=new Date(t);o.push([d.getUTCFullYear(),d.getUTCMonth()+1,d.getUTCDate()].join("-"))}
require("fs").writeFileSync("build/yt.txt",o.join("\n"));
