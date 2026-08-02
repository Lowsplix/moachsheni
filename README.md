# מוח שני (Moach Sheni)

<div dir="rtl">

תבנית מינימלית של "מוח שני": vault של קבצי markdown שמתעדכן אוטומטית, מופעל על ידי Claude Code (או כל coding agent אחר).

המטרה: שהאייג'נט ואתם תדעו את אותם דברים בדיוק. ככה הוא עובד ברמה שלכם, ורץ בצורה אוטונומית.

## מה יש בפנים

מבנה תיקיות שתואם את איך שעסק באמת עובד, ושלוש אוטומציות (skills) שמחזיקות אותו חי:

| Skill | מתי רץ | מה הוא עושה |
|---|---|---|
| `/daily-ops` | כל בוקר | עובר על כל ערוצי התקשורת (מייל, וואטסאפ, יומן, תמלולי פגישות) ומייצר משימות: הצעות מחיר לשלוח, חשבוניות, פולואפים |
| `/optimize` | פעם בשבוע | מוודא שאין כפילויות, קבצים במקום הלא נכון, או פתקים בלי frontmatter |
| `/dream` | כל לילה | עובר על לוג הפעולות של היום ומעביר את הנקודות החשובות לקובץ MEMORY הראשי. מסדר אותו ושומר שלא יתנפח. כן, אייג'נט שחולם |

## התקנה

</div>

```bash
git clone https://github.com/Lowsplix/moachsheni.git
cd moachsheni
claude
```

<div dir="rtl">

זהו. Claude Code קורא את `CLAUDE.md` אוטומטית ומכיר את כל החוקים והמבנה.

צעדים ראשונים:

1. מלאו את `Context/operator.md` (מי אתם) ואת `Context/organization.md` (מה העסק).
2. תתחילו לעבוד: פגישות נכנסות ל־`Intelligence/meetings/`, פרויקטים ל־`Projects/`.
3. הריצו `/daily-ops` בבוקר, `/dream` בלילה. אחרי כמה ימים תראו את `MEMORY.md` לומד אתכם.

## חיבור ערוצי תקשורת

`/daily-ops` משתמש בכל גישה שקיימת בסביבה שלכם: MCP connectors (Gmail, Calendar, WhatsApp) או כלי CLI. אין חיבור? הוא פשוט ידווח איזה ערוץ לא זמין. מתחילים עם מייל ויומן, מוסיפים בהדרגה.

## תזמון אוטומטי

אפשר להריץ ידנית, ואפשר לתזמן. לדוגמה עם cron:

</div>

```bash
# crontab -e
0 7 * * *  cd ~/moachsheni && claude -p "/daily-ops" --dangerously-skip-permissions
0 1 * * *  cd ~/moachsheni && claude -p "/dream" --dangerously-skip-permissions
0 8 * * 0  cd ~/moachsheni && claude -p "/optimize" --dangerously-skip-permissions
```

<div dir="rtl">

(ב־macOS עדיף LaunchAgents; ב־Claude Code אפשר גם scheduled tasks מובנים.)

## מבנה התיקיות

</div>

```
moachsheni/
├── CLAUDE.md              # חוקת ה-vault: ניתוב, חוקים, מערכת הזיכרון
├── MEMORY.md              # הזיכרון המרוכז. נכתב רק על ידי /dream
├── .claude/skills/        # שלוש האוטומציות
├── Context/               # מי אתם ומה העסק
├── Projects/              # תיקייה לכל פרויקט
├── Intelligence/          # פגישות, החלטות, מחקר שוק
├── Daily/                 # פתקי עבודה יומיים
├── Tasks/Tasks.md         # המשימות שנוצרות מ-/daily-ops
└── Memories/              # לוג יומי גולמי, חומר הגלם של /dream
```

<div dir="rtl">

נבנה על ידי [אדיר סלם](https://www.linkedin.com/in/adir-sellam/). שאלות? תכתבו לי בלינקדאין.

</div>

---

## English TL;DR

A minimal "second brain" template: a markdown vault operated by Claude Code that keeps itself up to date. Three skills do the magic: `/daily-ops` sweeps your communication channels every morning and turns what it finds into tasks, `/optimize` keeps the vault deduplicated and routed weekly, and `/dream` consolidates each day's raw activity log into a curated `MEMORY.md` every night (yes, a dreaming agent). Clone, run `claude`, fill in `Context/`, and start. Schedule the three skills with cron or LaunchAgents when you're ready.
