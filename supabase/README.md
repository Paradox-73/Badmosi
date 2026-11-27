# Player data setup

The game sends play events (club results, purchases, dialogue choices and so on) to a free Supabase project. The team reads them on the dashboard at https://paradox-73.github.io/Badmosi/dashboard/. Until steps 1 to 5 are done, the game sends nothing, and the dashboard shows only demo data.

1. Create the project. Sign in at https://supabase.com, choose **New project**, pick the free plan and the Mumbai region, and set a database password.
2. Create the table. Open **SQL Editor**, paste all of `supabase/schema.sql`, and choose **Run**. The script makes the `events` table, its access rules and the `dashboard_stats` function. You can run it again after an update.
3. Lock sign-ups. Open **Authentication > Sign In / Providers** and turn off **Allow new users to sign up**. Without this, anyone with the public key can make an account and read the data.
4. Add team logins. Open **Authentication > Users**, choose **Add user > Create new user**, and enter an email and a password for each team member. Tick **Auto Confirm User**.
5. Paste the keys. Open **Project Settings > API** and copy the **Project URL** and the **anon public** key. Paste them into:
   - `scripts/autoload/analytics.gd`, as `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
   - `dashboard/index.html`, as `SUPABASE_URL` and `SUPABASE_ANON_KEY` at the top of the script.

   Push to `main`. The Pages build publishes both.

The anon key is public by design: it can only add event rows, and the database checks each row. Never paste the **service_role** key into the game, the dashboard or the repo. It bypasses every access rule.

## What the database allows

| Who | Can do |
|---|---|
| Anyone with the anon key (the game) | Add rows to `events`, setting only `session_id`, `player_id`, `build`, `platform`, `event`, `props`. The event name must be 1 to 32 characters, and `props` must be a JSON object under 4 KB. `ts` always comes from the database clock. |
| Team logins | Read `events` and call `dashboard_stats(from, to, build)`. |

The game must send rows with the header `Prefer: return=minimal`, because the anon key cannot read rows back:

```
POST {SUPABASE_URL}/rest/v1/events
apikey: {SUPABASE_ANON_KEY}
Authorization: Bearer {SUPABASE_ANON_KEY}
Content-Type: application/json
Prefer: return=minimal

[{"session_id": "...", "player_id": "...", "build": "...", "platform": "web", "event": "club_end", "props": {"club": "quiz", "result": "won"}}]
```

## Dashboard notes

- Open `dashboard/index.html?demo` to see the page with made-up data, with or without a project.
- Days are counted in India time (UTC+5:30).
- "Came back next day" (D1) counts players seen again on the day after their first day. "Came back after a week" (D7+) counts players seen again 7 or more days after their first day. Each counts only players whose first day is old enough to qualify.
- "Earned" BP counts new runs only (`session_start` with `new_run: true`), because they start at 0 BP. Earned is BP at `session_end` plus BP spent in that session.
- The club funnel lists the main clubs in map order. Its order is copied from `scripts/data/clubs.gd`, so update `CLUB_ORDER` in the dashboard if the map changes.
