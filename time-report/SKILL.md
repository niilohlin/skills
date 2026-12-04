---
name: time-report
description: Do the monthly FlexHRM time report. Finds the days the user did not work last month (sick, VAB, vacation, leave) from Slack, registers them as absence in FlexHRM through the T3 preview browser, then marks the month Completed. Use when the user says "do my time report", "tidrapport", "fill in FlexHRM", "report my sick days", or "complete last month".
---

# Time report (FlexHRM)

The report is for the previous calendar month unless the user names another.
FlexHRM pre-fills every weekday with 8h attendance, so the only work is to
register absences and then complete the month.

## 1. Find the days not worked

The user's Slack ID is `U0B7L5YGFP0`. Load the Slack tools with ToolSearch
(`slack_search_public_and_private`). Search with
`filters: from:<@U0B7L5YGFP0> after:<last day of prev month> before:<first day of this month>`:

- `keywords: ["sick"]`, `["today"]`, and a natural-language query for
  "sick, staying home, bed, vacation, VAB, ledig, day off, leave, doctor".
  Absences are usually posted in **#team-online** in the morning
  ("staying in bed today", "woke up with a sore throat").
- Search others' messages mentioning "Niil" for "out sick", "off", "away".
- Find weekdays with no activity: list the month's weekdays, then run one
  `from:<@U0B7L5YGFP0> on:YYYY-MM-DD` search per weekday not already seen
  (limit 2, concise, all in parallel). For a silent or near-silent day, check
  GitHub: `gh search prs --author @me --created <date>` and
  `gh search commits --author-email niilohlin@gmail.com --committer-date <date>`.
- Swedish public holidays already show as no scheduled time; ignore them.

If a day is ambiguous (e.g. "sore throat, will be reachable" but a colleague
says "out sick"), ask with AskUserQuestion: full day / half day / worked. Put
the evidence in the question.

## 2. Open FlexHRM and log in

Load the preview tools with ToolSearch (`preview_open`, `preview_evaluate`,
`preview_snapshot`, `preview_wait_for`, `send_to_user`).

```
preview_open url=https://mobile.flexhrm.com/#tidrapportSammanstallningPage
```

It lands on Visma Connect login. Never ask for the password; tell the user
with `send_to_user` to sign in in the preview tab, then
`preview_wait_for urlIncludes="mobile.flexhrm.com/#" timeoutMs=60000`
(repeat a few times if needed). Ask your question in step 1 while they log in.

## 3. Driving the UI

FlexHRM mobile is jQuery Mobile. Playwright clicks time out and do nothing.
Use `preview_evaluate` and trigger jQuery's custom event instead:

```js
$(el).trigger('clickTrigger')   // tiles, list rows, buttons, side-panel items
```

Fall back to `$(el).trigger('click')`, and for the **date picker** cells and
month arrows (`li.calprevmonth`, day `<li>`) dispatch touch events:

```js
const r=el.getBoundingClientRect(); const t=new Touch({identifier:1,target:el,clientX:r.x+5,clientY:r.y+5});
el.dispatchEvent(new TouchEvent('touchstart',{touches:[t],changedTouches:[t],bubbles:true,cancelable:true}));
el.dispatchEvent(new TouchEvent('touchend',{touches:[],changedTouches:[t],bubbles:true,cancelable:true}));
```

Wrap each evaluate in `(async()=>{...})()` (top-level `const` collides between
calls), wait ~1.5–3s after each action, and read
`location.hash` + `document.querySelector('.ui-page-active').innerText` to
confirm. Check before retrying a save so you don't create duplicates.

## 4. Register each absence

The time report has no sick-leave code; absence goes through **Absence**.

1. `location.hash='#startPage'`, then `$('#franvaroansokan').trigger('clickTrigger')`
   → `#franvaroansokanOversiktPage` (lists existing absences; check it isn't already there).
2. `+`: `$('#franvaroansokanOversiktPage .circleMenuButton').trigger('clickTrigger')`
   → `#franvaroansokanSammanstallningPage`.
3. Reason: `$('div#franvaroOrsak.flexListItem').trigger('clickTrigger')` → `#flexListPage`;
   click the row whose text is `Sick leave` (others: `Care of sick child` = VAB,
   `Vacation`, `Parental leave`, `Leave of absence`, …) via its `.closest('.flexListItem')`.
4. From date: `$('#franvaroFrom').trigger('clickTrigger')` → `#datePage`. It opens on
   the current month; touch `li.calprevmonth` until the header shows the right
   month, touch the day `<li>` with no class whose text is the day number (it
   gets class `selected`), then `$('#datePickerOkButton').trigger('clickTrigger')`.
   Start time defaults to 9:00 AM.
5. End date: same with `#franvaroTo`. End time defaults to 6:00 PM (full day).
   For a multi-day absence pick the last day. For a part day, set the times via
   `#franvarofromKlockslag` / `#franvaroTomklockslag`.
6. Save: `$('#saveButton').trigger('clickTrigger')` → back on the overview with
   the new row in status **Registered**.

## 5. Complete the month

1. `location.hash='#startPage'`, `$('#tidrapport').trigger('clickTrigger')`.
2. Side panel: `$('#panel-listitem-2').trigger('clickTrigger')` (Monthly view).
   The month view sits below the absence list.
3. It opens on the current month. Go back with
   `$('#tidrapportSammanstallningHeader .leftContent .arrowWrapper').trigger('clickTrigger')`.
4. Verify: Total registered time = Scheduled time, and each absence day shows
   `Absence 8,00` instead of Attendance.
5. `$('#panel-listitem-3').trigger('clickTrigger')` (Complete days; panel ids
   shift between views, so check the text is "Complete days") →
   `#tidrapportAttesteringAvPeriodPage` with the month's From/End dates and
   **Complete** preselected (`#attesteraButton`). Check the dates, then
   `$('#savePeriodButton').trigger('clickTrigger')`.
6. Confirm the month header says **Completed** and no day says Preliminary.

## 6. Report

List each absence registered with the Slack evidence (channel, quote, date),
the month totals (attendance / absence / scheduled), and that the month is
Completed. Close the preview tab unless the user wants it.
