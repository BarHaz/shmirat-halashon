"""Two extra pages for the rabbi: the tools added in version 1.6."""
import json, os, asyncio
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make.py'), encoding='utf-8').read().replace('asyncio.run(main(', '0 and asyncio.run(main(')
exec(src)
T = json.loads(open(R + '/app/assets/tools.js', encoding='utf-8').read().split('=', 1)[1])
mk = '<div class="mk"><span><i></i>מאושר</span><span><i></i>לתקן</span></div><div class="ln"></div>'
x = f'<h1 style="font-size:24pt">נספח: תוכן חדש באפליקציה</h1><p class="sub">השלמה למסמך "שמירת הלשון, נוסחים לבדיקת רב"</p><p>נוספו לאפליקציה רשימת תנאים לבדיקה עצמית ומילון מושגים. גם הם נכתבו בעזרת כלי בינה מלאכותית מתוך לשון הספר, <b>ועדיין לא עברו בדיקה של רב</b>.</p><p style="margin-top:6pt">כל עוד לא סומנו כל התנאים מופיע: "עדיין לא מספרים". כשכולם סומנו מופיע: "סימנת את כל התנאים. זו לא הוראת היתר. יש בהם פרטים נוספים, ולכן לפני שמספרים שואלים רב, ואומרים רק את מה שנחוץ."</p>'
for c in T['checks']:
    h = D[c['ref']]
    x += f'<div class="s" style="margin-top:10pt"><div class="a"><div class="n">{h["ref"]}</div><p class="sh">{c["title"]}</p><p>{c["intro"]}</p><ol style="margin:4pt 0;padding-inline-start:16pt">{"".join(f"<li>{e(i)}</li>" for i in c["items"])}</ol>{mk}<div class="ln"></div></div><div class="o">{e(h["src"])}</div></div>'
x += '<h2 style="font-size:18pt;margin-top:16pt">מושגים</h2>' + ''.join(f'<div class="a" style="padding:8pt 0;border-bottom:.6pt solid #b9ae9f"><b>{t[0]}</b> ({D[t[2]]["ref"]})<br>{t[1]}{mk}</div>' for t in T['terms'])
BI = json.load(open(R + '/data/biur.json', encoding='utf-8'))
x += '<h2 style="font-size:18pt;margin-top:16pt">ביאור לפתיחה (גרסה 1.7)</h2><p>מופיע מתחת לסעיפים ' + ' ו'.join(D[[i['id'] for i in D].index(k)]['ref'] for k in BI) + ', תחת הכותרת "ביאור של האפליקציה, לא מלשון הספר". הרשימה נכתבה מהזיכרון של כלי הבינה המלאכותית ולא הושוותה ללשון הפתיחה. נא לבדוק שכל פסוק אכן נמנה שם, ושההסבר לצידו נכון.</p>'
x += '<div class="a" style="padding:8pt 0;white-space:pre-line">' + e(next(iter(BI.values()))) + mk + '</div>'
x += '<p style="margin-top:12pt">כמו כן נוספו בסוף 52 סעיפים קישורים "ראו גם בספר" לסעיפים שהחפץ חיים עצמו מפנה אליהם (למשל "עיין לעיל בכלל ז סעיף ב"). הם לקוחים מלשון הספר ואינם תוכן חדש.</p>'
async def go():
    async with async_playwright() as p:
        b = await p.chromium.launch(); g = await b.new_page(); await g.set_content(f'<!doctype html><html lang="he" dir="rtl"><head><meta charset="utf-8"><title>נספח לבדיקת רב</title><style>{css}</style></head><body>{x}</body></html>'); await g.evaluate('document.fonts.ready')
        o = R + '/review/nispach-bdikat-rav.pdf'; await g.pdf(path=o, format='A4', margin=dict(top='15mm', bottom='15mm', left='15mm', right='15mm')); await b.close(); print(len(PdfReader(o).pages), 'pages')
asyncio.run(go())
