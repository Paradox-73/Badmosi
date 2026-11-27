-- Badmosi player data. Paste the whole file into the Supabase SQL editor and run it.
-- Safe to run again: every statement replaces or skips what already exists.

create table if not exists public.events (
  id         bigint generated always as identity primary key,
  ts         timestamptz not null default now(),
  session_id text not null,
  player_id  text not null,
  build      text,
  platform   text,
  event      text not null,
  props      jsonb not null default '{}'::jsonb
);

create index if not exists events_event_ts_idx on public.events (event, ts);
create index if not exists events_session_idx on public.events (session_id);

alter table public.events enable row level security;

-- The game holds the public anon key, so anon may only add rows, and only these columns:
-- ts and id always come from the database.
revoke all on public.events from anon, authenticated, public;
grant insert (session_id, player_id, build, platform, event, props) on public.events to anon;
grant select on public.events to authenticated;

drop policy if exists events_anon_insert on public.events;
create policy events_anon_insert on public.events
  for insert to anon
  with check (
    char_length(event) between 1 and 32
    and char_length(session_id) between 1 and 64
    and char_length(player_id) between 1 and 64
    and coalesce(char_length(build), 0) <= 32
    and coalesce(char_length(platform), 0) <= 16
    and jsonb_typeof(props) = 'object'
    and pg_column_size(props) < 4096
  );

drop policy if exists events_team_select on public.events;
create policy events_team_select on public.events
  for select to authenticated
  using (true);

-- props come from players' machines, so a bad number must read as null, not fail the whole query.
create or replace function public.try_num(t text)
returns numeric
language sql immutable
set search_path = ''
as $$
  select case when t ~ '^-?[0-9]{1,12}(\.[0-9]{1,6})?$' then t::numeric end
$$;

-- Everything the dashboard shows, for one date range (inclusive, India time, UTC+5:30, which has no daylight saving) and one build
-- (null = all builds), in a single call.
create or replace function public.dashboard_stats(p_from date, p_to date, p_build text default null)
returns jsonb
language sql stable
security invoker
set search_path = public
as $$
with
ev as (
  select * from events
  where ts >= (p_from::timestamp at time zone interval '+05:30')
    and ts <  ((p_to + 1)::timestamp at time zone interval '+05:30')
    and (p_build is null or build = p_build)
),
sess as (
  select
    session_id,
    min(player_id) as player_id,
    min(platform) as platform,
    (min(ts) at time zone interval '+05:30')::date as day,
    coalesce(
      max(try_num(props->>'seconds')) filter (where event = 'session_end'),
      extract(epoch from max(ts) - min(ts))
    ) as length_s,
    (array_agg(props->>'character' order by ts desc) filter (where event = 'session_start'))[1] as character,
    coalesce(bool_or(props->>'new_run' = 'true') filter (where event = 'session_start'), false) as new_run,
    max(try_num(props->>'bp')) filter (where event = 'session_end') as end_bp,
    coalesce(sum(try_num(coalesce(props->>'price', props->>'cost')))
      filter (where event in ('purchase', 'chest_open', 'skill_upgrade')), 0) as spent
  from ev
  group by session_id
),
-- shortcut: first_seen and act scan the whole table; add an index on (player_id, ts) past ~1M rows.
first_seen as (
  select player_id, (min(ts) at time zone interval '+05:30')::date as d0
  from events group by player_id
),
act as (
  select distinct player_id, (ts at time zone interval '+05:30')::date as d from events
),
today as (select (now() at time zone interval '+05:30')::date as d),
cohort as (
  select f.player_id, f.d0,
    exists (select 1 from act a where a.player_id = f.player_id and a.d = f.d0 + 1) as back_d1,
    exists (select 1 from act a where a.player_id = f.player_id and a.d >= f.d0 + 7) as back_d7
  from first_seen f
  where f.d0 between p_from and p_to
)
select jsonb_build_object(
  'range', jsonb_build_object('from', p_from, 'to', p_to, 'build', p_build),

  'builds', (select coalesce(jsonb_agg(b order by last desc), '[]')
             from (select build as b, max(ts) as last from events where build is not null group by build) x),

  'kpis', (select jsonb_build_object(
      'players', count(distinct player_id),
      'sessions', count(*),
      'median_session_s', percentile_cont(0.5) within group (order by length_s),
      'expelled_sessions', (select count(distinct session_id) from ev where event = 'expelled'),
      'warned_sessions', (select count(distinct session_id) from ev where event = 'sdc_warning')
    ) from sess),

  'daily', (select coalesce(jsonb_agg(jsonb_build_object(
      'day', day, 'players', players, 'sessions', sessions,
      'new_players', new_players, 'returning_players', players - new_players) order by day), '[]')
    from (
      select s.day, count(distinct s.player_id) as players, count(*) as sessions,
        count(distinct s.player_id) filter (where f.d0 = s.day) as new_players
      from sess s join first_seen f using (player_id)
      group by s.day
    ) d),

  -- buckets: 0 under 1 min, 1 = 1-5, 2 = 5-15, 3 = 15-30, 4 = 30-60, 5 = 60+ min
  'session_lengths', (select coalesce(jsonb_agg(jsonb_build_object('bucket', b, 'sessions', n) order by b), '[]')
    from (
      select case when length_s < 60 then 0 when length_s < 300 then 1 when length_s < 900 then 2
                  when length_s < 1800 then 3 when length_s < 3600 then 4 else 5 end as b,
             count(*) as n
      from sess group by 1
    ) h),

  'retention', (select jsonb_build_object(
      'd1_players', count(*) filter (where d0 <= (select d from today) - 1),
      'd1_back',    count(*) filter (where d0 <= (select d from today) - 1 and back_d1),
      'd7_players', count(*) filter (where d0 <= (select d from today) - 7),
      'd7_back',    count(*) filter (where d0 <= (select d from today) - 7 and back_d7)
    ) from cohort),

  'clubs', (select coalesce(jsonb_agg(to_jsonb(c)), '[]')
    from (
      select props->>'club' as club,
        count(*) filter (where event = 'club_start') as started,
        count(*) filter (where event = 'club_end' and props->>'result' = 'won') as won,
        count(*) filter (where event = 'club_end' and props->>'result' = 'lost') as lost,
        count(*) filter (where event = 'club_end' and props->>'result' = 'quit') as quit,
        percentile_cont(0.5) within group (order by try_num(props->>'seconds'))
          filter (where event = 'club_end') as median_s
      from ev
      where event in ('club_start', 'club_end') and props ? 'club'
      group by 1
    ) c),

  'sdc', (select coalesce(jsonb_agg(to_jsonb(s) order by warnings desc), '[]')
    from (
      select coalesce(props->>'where', '?') as "where",
        count(*) filter (where event = 'sdc_warning') as warnings,
        count(*) filter (where event = 'expelled') as expelled
      from ev where event in ('sdc_warning', 'expelled')
      group by 1
    ) s),

  'characters', (select coalesce(jsonb_agg(to_jsonb(x) order by coalesce(x.picks, 0) desc), '[]')
    from (
      select coalesce(p.character, o.character) as character,
        coalesce(p.picks, 0) as picks, coalesce(o.sessions, 0) as sessions,
        coalesce(o.won, 0) as won, coalesce(o.club_ends, 0) as club_ends,
        coalesce(o.expelled, 0) as expelled
      from (select props->>'character' as character, count(*) as picks
            from ev where event = 'character_pick' group by 1) p
      full join (
        select s.character,
          count(distinct s.session_id) as sessions,
          count(*) filter (where e.event = 'club_end' and e.props->>'result' = 'won') as won,
          count(*) filter (where e.event = 'club_end') as club_ends,
          count(*) filter (where e.event = 'expelled') as expelled
        from sess s join ev e using (session_id)
        where s.character is not null
        group by 1
      ) o on o.character = p.character
    ) x),

  'economy', jsonb_build_object(
    'sinks', (select coalesce(jsonb_agg(to_jsonb(k)), '[]')
      from (
        select case event when 'purchase' then 'shop' when 'chest_open' then 'chest' else 'skill' end as sink,
          count(*) as n, coalesce(sum(try_num(coalesce(props->>'price', props->>'cost'))), 0) as bp
        from ev where event in ('purchase', 'chest_open', 'skill_upgrade')
        group by 1
      ) k),
    'top_purchases', (select coalesce(jsonb_agg(to_jsonb(t) order by n desc, bp desc), '[]')
      from (
        select props->>'item' as item, props->>'shop' as shop, count(*) as n,
          coalesce(sum(try_num(props->>'price')), 0) as bp
        from ev where event = 'purchase'
        group by 1, 2 order by n desc, bp desc limit 12
      ) t),
    -- Only new runs start at 0 BP, so only there is "BP at the end + BP spent" what the run earned.
    'new_runs', (select jsonb_build_object('sessions', count(*), 'earned', coalesce(sum(end_bp + spent), 0),
                                           'spent', coalesce(sum(spent), 0))
                 from sess where new_run and end_bp is not null),
    'reached_3000', (select count(distinct player_id) from ev
      where (event = 'purchase' and try_num(props->>'bp_after') + try_num(props->>'price') >= 3000)
         or (event = 'session_end' and try_num(props->>'bp') >= 3000)),
    'bought_extinguisher', (select count(distinct player_id) from ev
      where event = 'purchase' and props->>'item' ilike '%extinguisher%')
  ),

  'chests', (select coalesce(jsonb_agg(to_jsonb(c)), '[]')
    from (
      select props->>'chest' as chest, props->>'rarity' as rarity, count(*) as n,
        coalesce(sum(try_num(props->>'cost')), 0) as bp
      from ev where event = 'chest_open'
      group by 1, 2
    ) c),

  'dialogue', (select coalesce(jsonb_agg(to_jsonb(d)), '[]')
    from (
      select props->>'npc' as npc, props->>'node' as node, props->>'choice' as choice, count(*) as n,
        avg(try_num(props->>'good')) as good, avg(try_num(props->>'helpful')) as helpful,
        avg(try_num(props->>'fun')) as fun
      from ev where event = 'dialogue_choice'
      group by 1, 2, 3
    ) d),

  'quests', (select coalesce(jsonb_agg(to_jsonb(q) order by q.started desc), '[]')
    from (
      select props->>'quest' as quest,
        count(distinct player_id) filter (where props->>'state' = 'active') as started,
        count(distinct player_id) filter (where props->>'state' = 'done') as done,
        count(distinct player_id) filter (where props->>'state' = 'failed') as failed
      from ev where event = 'quest'
      group by 1
    ) q),

  'platforms', (select coalesce(jsonb_agg(to_jsonb(p) order by p.sessions desc), '[]')
    from (
      select coalesce(platform, '?') as platform, count(*) as sessions, count(distinct player_id) as players
      from sess group by 1
    ) p),

  'options', (select coalesce(jsonb_agg(to_jsonb(o) order by o.n desc), '[]')
    from (
      select props->>'key' as key, props->>'value' as value, count(*) as n
      from ev where event = 'option_changed'
      group by 1, 2 order by n desc limit 30
    ) o),

  'events', (select coalesce(jsonb_agg(to_jsonb(e) order by e.n desc), '[]')
    from (select event, count(*) as n from ev group by 1) e)
)
$$;

revoke all on function public.dashboard_stats(date, date, text) from public, anon;
grant execute on function public.dashboard_stats(date, date, text) to authenticated;
