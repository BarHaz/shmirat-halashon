"""Printable review document for the rabbi: every section beside the original text."""
import base64, html, json, os, re, asyncio
from playwright.async_api import async_playwright
from pypdf import PdfReader
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); e = html.escape
D = json.loads(open(R + '/app/assets/data.js', encoding='utf-8').read().split('=', 1)[1])
KL = {'L': ["איסור הדיבור בגנות אדם","כשהדבר נאמר בפני שלושה","בפניו, בצחוק וברמז","דברים שבין אדם למקום","לומר על אדם שהוא חסר","לא להאמין ולא להקשיב","כשרבים מספרים וכשיש סימנים","על מי ובפני מי אסור","אבק לשון הרע","מתי מותר לספר לתועלת"],
      'R': ["מהי רכילות","כשהדבר כבר ידוע","בפניו ושלא בפניו","כשהאדם כבר יודע","לא להאמין ולא להקשיב","כשרבים מספרים וכשיש סימנים","על מי ובפני מי אסור","אבק רכילות","מתי צריך להזהיר"]}
PART = {'L': 'הלכות לשון הרע', 'R': 'הלכות רכילות'}; AB = 'אבגדהוזחטי'
num = lambda n: {15: 'טו', 16: 'טז'}.get(n) or ('י' if n >= 10 else '') + ['', *'אבגדהוזחט'][n % 10]
font = ''.join(f'@font-face{{font-family:F;font-weight:{w};src:url(data:font/woff2;base64,{base64.b64encode(open(f"{R}/web/font/package/files/frank-ruhl-libre-{s}-{w}-normal.woff2","rb").read()).decode()});unicode-range:{u}}}'
               for s, u in (('hebrew', 'U+0590-05FF,U+200C-2010,U+25CC,U+FB1D-FB4F'), ('latin', 'U+0000-00FF,U+2000-206F')) for w in (400, 500, 700, 900))
css = font + '''@page{size:A4}*{box-sizing:border-box}body{margin:0;font:400 12pt/1.5 F,serif;color:#1d1712}h1,h2,h3,p{margin:0}
h1{font-size:30pt;font-weight:900;line-height:1.15}.sub{font-size:15pt;margin:4pt 0 20pt}h3{font-size:14pt;font-weight:700;margin:16pt 0 4pt}.intro p{margin:0 0 7pt}.intro ol{margin:0;padding-inline-start:18pt}.intro li{margin:0 0 9pt}
.ln{border-bottom:.6pt solid #8d8173;height:20pt}.toc{break-before:page}.toc table{width:100%;border-collapse:collapse}.toc td{padding:4.5pt 2pt;border-bottom:.5pt solid #cfc6b9}.toc td:last-child{text-align:left;width:40pt}.toc .p td{font-weight:700;font-size:14pt;padding-top:14pt;border-bottom:1pt solid #1d1712}
h2{font-size:21pt;font-weight:900;break-after:avoid}.kl{break-before:page;border-bottom:2.2pt double #1d1712;padding-bottom:6pt;margin-bottom:4pt}.kl small{display:block;font-size:13pt;font-weight:500}
.h{display:grid;grid-template-columns:43% 1fr;gap:16pt}.s{display:grid;grid-template-columns:43% 1fr;gap:16pt;padding:11pt 0 13pt;border-bottom:.6pt solid #b9ae9f}
.a{break-inside:avoid}.a .n{font-weight:700;font-size:12pt;display:flex;justify-content:space-between;gap:8pt}.rv{font-weight:700;border:.8pt solid #1d1712;padding:0 5pt;font-size:11pt;white-space:nowrap}
.sh{font-size:15pt;font-weight:700;line-height:1.3;margin:4pt 0 5pt}.nt{border-inline-start:2pt solid #1d1712;padding-inline-start:8pt;margin:6pt 0;font-size:11.5pt}.nt b{display:block}
.mk{display:flex;gap:20pt;margin-top:8pt;font-weight:500;align-items:center}.mk i{display:inline-block;width:11pt;height:11pt;border:1pt solid #1d1712;margin-inline-end:5pt;vertical-align:-1.5pt}
.o{font-size:12pt;line-height:1.72;white-space:pre-line;orphans:3;widows:3}.lab{font-size:11pt;font-weight:500;padding:8pt 0 0}'''
def body(pages):
    flagged = sum(h['rav'] for h in D); notes = sum(bool(h['note']) for h in D)
    x = f'''<section class="intro"><h1>שמירת הלשון</h1><p class="sub">נוסחים לבדיקת רב, לפני פרסום האפליקציה לציבור</p>
<p>לכבוד הרב,</p><p>האפליקציה "שמירת הלשון" מציגה בכל בוקר הלכה אחת בהלכות לשון הרע ורכילות, לפי סדר הספר חפץ חיים. היא חינמית ונועדה לזיכוי הרבים. אודה לרב אם יוכל לעיין בנוסחים, כדי שלא תצא מתחת ידינו תקלה.</p>
<p>הנוסחים הקצרים וההסברים נכתבו בעזרת כלי בינה מלאכותית, מתוך לשון הספר, <b>ועדיין לא עברו בדיקה של רב</b>. לכן חשוב במיוחד לבדוק אם קיצור כלשהו שינה את הדין או השמיט תנאי.</p>
<h3>מה יש במסמך</h3><p>{len(D)} סעיפים. בצד ימין מה שהמשתמש רואה: השורה המודגשת מופיעה בהתראה על המסך, וההסבר מופיע כשפותחים את האפליקציה. בצד שמאל לשון החפץ חיים, שגם היא מופיעה באפליקציה.</p>
<h3>איך מסמנים</h3><p>בכל סעיף מסמנים "מאושר" או "לתקן", ואפשר לכתוב את התיקון בשורות או על הנוסח עצמו. אם הזמן קצר, כדאי להתחיל ב־{flagged} הסעיפים שמסומנים <span class="rv">היתר או תנאי</span>. באפליקציה מופיע בהם המשפט: "בסעיף הזה יש היתרים או פרטים שתלויים במקרה. למעשה שואלים רב."</p>
<h3>שאלות להכרעת הרב</h3><ol>
<li>האם המשפט הזה מספיק בסעיפי ההיתר, או שיש סעיפים שלא ראוי להציג כהתראה קצרה? הכוונה במיוחד לסעיפים על מי שמוחזק לרשע או כופר: לשון הרע, כלל ד סעיף ז, כלל ז סעיף ה, וכלל ח סעיפים ה עד ז.<div class="ln"></div></li>
<li>בהגדרות האפליקציה כתוב: "ההלכות האלה אינן סיבה לשתוק על אלימות, על פגיעה או על סכנה", עם הפניה למשטרה ולמוקד הרווחה. ב־{notes} סעיפים הוספה הערה שאינה מהספר, והיא מסומנת כך. האם הנוסח ראוי?<div class="ln"></div></li>
<li>ההתראות אינן מופיעות בשבת ובחג לפי מנהג ארץ ישראל, וגם לא בערב שבת וערב חג משעה 15:00. האם נדרש שינוי?<div class="ln"></div></li>
<li>הערות כלליות:<div class="ln"></div><div class="ln"></div></li></ol>
<p style="margin-top:16pt">שם הרב: ______________________ &nbsp;&nbsp; תאריך: ________________ &nbsp;&nbsp; חתימה: ________________</p></section>
<section class="toc"><h1 style="font-size:22pt">תוכן</h1><table>'''
    for p in 'LR':
        x += f'<tr class="p"><td colspan="2">{PART[p]}</td></tr>' + ''.join(f'<tr><td>כלל {AB[k]}: {t}</td><td>{pages.get(p + str(k), "")}</td></tr>' for k, t in enumerate(KL[p]))
    x += '</table></section>'
    last = None
    for h in D:
        key = h['p'] + str(h['k'] - 1)
        if key != last:
            x += f'<div class="kl"><h2 id="{key}"><small>{PART[h["p"]]}</small>כלל {AB[h["k"]-1]}: {KL[h["p"]][h["k"]-1]}</h2></div><div class="h lab"><span>מה שמופיע באפליקציה</span><span>לשון החפץ חיים</span></div>'; last = key
        x += f'''<div class="s"><div class="a"><div class="n"><span>כלל {AB[h["k"]-1]}, סעיף {num(h["s"])}</span>{'<span class="rv">היתר או תנאי</span>' if h["rav"] else ""}</div><p class="sh">{e(h["short"])}</p><p>{e(h["ex"])}</p>
{f'<div class="nt"><b>הערת האפליקציה, לא מהספר</b>{e(h["note"])}</div>' if h["note"] else ""}<div class="mk"><span><i></i>מאושר</span><span><i></i>לתקן</span></div><div class="ln"></div><div class="ln"></div></div><div class="o">{e(h["src"])}</div></div>'''
    return f'<!doctype html><html lang="he" dir="rtl"><head><meta charset="utf-8"><title>שמירת הלשון: נוסחים לבדיקת רב</title><style>{css}</style></head><body>{x}</body></html>'
async def main(out):
    async with async_playwright() as p:
        b = await p.chromium.launch(); pages = {}
        for _ in range(2):
            g = await b.new_page(); await g.set_content(body(pages)); await g.evaluate('document.fonts.ready')
            await g.pdf(path=out, format='A4', outline=True, tagged=True, display_header_footer=True, header_template='<span></span>',
                        footer_template='<div style="font-size:9pt;width:100%;text-align:center;font-family:serif"><span class="pageNumber"></span></div>',
                        margin=dict(top='15mm', bottom='16mm', left='15mm', right='15mm'))
            await g.close(); r = PdfReader(out); flat = []
            def walk(o):
                for i in o: walk(i) if isinstance(i, list) else flat.append(i)
            walk(r.outline); hs = [i for i in flat if 'כלל' in i.title]
            keys = [q + str(k) for q in 'LR' for k in range(len(KL[q]))]; assert len(hs) == len(keys), len(hs)
            pages = {k: r.get_destination_page_number(i) + 1 for k, i in zip(keys, hs)}
        print(len(r.pages), 'pages', pages); await b.close()
asyncio.run(main(os.path.join(R, 'review', 'bdikat-rav-shmirat-halashon.pdf')))
