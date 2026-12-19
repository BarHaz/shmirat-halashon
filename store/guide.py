"""Builds the upload guide (one self-contained page with copy buttons) from texts.json."""
import json, html, os
D = os.path.dirname(os.path.abspath(__file__)); t = json.load(open(D + '/texts.json', encoding='utf-8')); e = html.escape
box = lambda title, key, hint='': f'<section class="f"><div class="h"><h3>{title}</h3><button type="button" data-c="{key}">העתקה</button></div>{f"<p>{hint}</p>" if hint else ""}<pre id="{key}">{e(t[key])}</pre></section>'
steps = [
 ('פתיחת חשבון', 'ב־play.google.com/console בוחרים חשבון אישי. משלמים 25 דולר פעם אחת, מאמתים זהות ומאמתים מכשיר אנדרואיד. להפעיל אימות דו־שלבי בחשבון גוגל הזה.'),
 ('דף למדיניות הפרטיות', 'ב־sites.google.com פותחים אתר חדש, מדביקים את נוסח המדיניות שבהמשך, ממלאים שם ומייל ומפרסמים כך שכל אחד יכול לראות. את הקישור שומרים.'),
 ('יצירת האפליקציה', 'לוחצים "יצירת אפליקציה", וממלאים את השם ואת התשובות שבטבלה.'),
 ('דף החנות', 'מדביקים את התיאורים, ומעלים מהתיקייה הזו את האייקון, את תמונת הנושא ואת שבע תמונות המסך לפי המספר שלהן.'),
 ('טפסי תוכן האפליקציה', 'עונים לפי הטבלה. אם מופיעה שאלה שלא כתובה כאן, עונים לפי האמת או שואלים אותי.'),
 ('בדיקה פנימית', 'מעלים את הקובץ shmirat-halashon-1.7.aab למסלול הבדיקה הפנימית, מוסיפים את המייל שלכם ומתקינים מהקישור. קודם מסירים את הגרסה שהותקנה מהקובץ, כי לגרסה מהחנות יש חתימה אחרת.'),
 ('בדיקה סגורה', 'אחרי שהכול עובד, מקדמים את אותה גרסה למסלול הבדיקה הסגורה ומוסיפים לפחות 12 בודקים. הם צריכים להישאר רשומים 14 יום ברצף.'),
 ('בקשה לפרסום', 'אחרי 14 יום לוחצים על הבקשה לגישה לפרסום ועונים על השאלות לגבי הבדיקה. לפני כן, רב עובר על הנוסחים.')]
out = f'''<!doctype html><html lang="he" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>העלאה לחנות</title><style>
:root{{color-scheme:light dark;--bg:#F4F2EE;--s:#fff;--ink:#241B15;--soft:#65594E;--line:#DCD5CA;--a:#7A4A1E}}@media(prefers-color-scheme:dark){{:root{{--bg:#202423;--s:#2A2F2D;--ink:#F0E9DD;--soft:#B5AB9C;--line:#3D4340;--a:#E6C27A}}}}
body{{margin:0;background:var(--bg);color:var(--ink);font:17px/1.6 "Segoe UI",Arial,sans-serif}}main{{max-width:760px;margin:0 auto;padding:36px 20px 80px}}h1{{font-size:32px;margin:0 0 6px}}h2{{font-size:23px;margin:44px 0 12px}}h3{{font-size:17px;margin:0}}p{{margin:4px 0 10px}}
ol{{padding-inline-start:26px;margin:0}}li{{padding:8px 4px}}li b{{display:block}}.f{{background:var(--s);border:1px solid var(--line);padding:14px 18px;margin:0 0 14px}}.h{{display:flex;justify-content:space-between;align-items:center;gap:12px}}.f p{{color:var(--soft);font-size:15px}}
pre{{white-space:pre-wrap;font:inherit;margin:10px 0 0}}button{{font:inherit;font-weight:600;color:var(--a);background:none;border:1.5px solid var(--a);border-radius:4px;min-height:40px;min-width:92px;cursor:pointer}}:focus-visible{{outline:3px solid var(--a);outline-offset:2px}}
table{{width:100%;border-collapse:collapse;background:var(--s)}}th,td{{text-align:start;vertical-align:top;padding:11px 14px;border:1px solid var(--line)}}th{{width:34%;font-weight:600}}</style></head><body><main>
<h1>העלאה לחנות</h1><p>שמירת הלשון, גרסה 1.7</p><h2>הסדר</h2><ol>{"".join(f"<li><b>{a}</b>{b}</li>" for a, b in steps)}</ol>
<h2>טקסטים לדף החנות</h2>{box("שם האפליקציה","name")}{box("תיאור קצר","short")}{box("תיאור מלא","full")}{box("הערות לגרסה","notes")}
<h2>מדיניות פרטיות</h2>{box("הנוסח המלא","privacy","יש למלא שם ומייל במקום הסוגריים המרובעים.")}
<h2>תשובות לטפסים</h2><table>{"".join(f"<tr><th>{e(a)}</th><td>{e(b)}</td></tr>" for a, b in t["answers"])}</table></main>
<script>document.querySelectorAll("button").forEach(b=>b.onclick=async()=>{{const p=document.getElementById(b.dataset.c);try{{await navigator.clipboard.writeText(p.textContent)}}catch(e){{const r=document.createRange();r.selectNodeContents(p);const s=getSelection();s.removeAllRanges();s.addRange(r);document.execCommand("copy")}}b.textContent="הועתק";setTimeout(()=>b.textContent="העתקה",1500)}})</script></body></html>'''
open(D + '/guide.html', 'w', encoding='utf-8').write(out)
