-- Slate Custom SQL query "campus_schedule" for the Directors Portal (portal campus_portal, Output Node
-- campus_schedule; query id 1eeea0d8-19e3-4dcf-8652-d87eabf7c735). Feeds the page's Schedule menu item:
-- the events and Deliver mailings whose Realm is the director's campus.
--
-- Same access check and the same __ADMIN_EMAIL__ placeholder as campus-portal-rows.sql (replace it when
-- pasting into Slate; the repo is public). A user gets rows only for campuses they hold Record Access to.
--
-- Realm map (Slate realms, 2026-12-17). The bilingual programs have no realm yet, so program directors get
-- no rows here; creating MB / KB realms is noted on IT-367. To add one, add a row to `realms`.
-- Realms were barely used on 2026-12-17 (no campus realm had an upcoming event or mailing), so the page
-- fills as staff set the campus realm on events ([form].[realm]) and mailings ([message.mailing].[realm]).
--
-- Columns: k ('event' | 'mailing'), scope ('campus:AZC'), id, name, start, finish (yyyy-mm-dd hh:mi:ss),
-- place (event location), status, n (event: registrations not cancelled; mailing: messages delivered).
-- Events: dated forms from 60 days back on. Mailings: not archived, touched or running in the last year.

with cfg as (
  select cast('__ADMIN_EMAIL__' as varchar(200)) as admin_email
),
realms as (
  select * from (values
    ('AZC',  'abd80e85-09bc-4a87-8464-a34dd1c7ec2e', 'e050115a-6cf3-4e2f-8e5d-572f788f1f2c'),   -- Arizona Campus
    ('BAC',  '7c99a8f4-bb9d-4b46-b18d-e48ff7358867', 'fdf8662f-fca3-424c-9753-0a4920e56d70'),   -- Bay Area Campus
    ('PNWC', 'f0524e83-f0dd-4da3-a450-4e2bfbf4980a', '4f8d79fa-e3bc-4afa-9fb9-45a068395c6c'),   -- Pacific Northwest Campus
    ('RMC',  '25461a36-4e3d-41b3-b746-6aff917c7593', 'ac9d419c-e4b3-4c26-a059-74744b6489fa')    -- Rocky Mountain Campus
  ) v(code, pop, realm)
),
grants as (
  select r.code, r.realm
  from realms r
  where exists (
          select 1 from [role.user] ru join [role] ro on ro.[id] = ru.[role]
          where ru.[user] = @identity and ro.[name] = 'Record Access'
            and cast(ru.[population] as varchar(40)) = r.pop)
     or exists (
          select 1 from [user] ux
          where ux.[id] = @identity and ux.[email] = (select admin_email from cfg))
)
select cast('event' as varchar(10)) as k, cast('campus:' + g.code as varchar(40)) as scope,
  cast(f.[id] as varchar(40)) as id,
  cast(coalesce(f.[summary], fp.[summary], f.[name]) as varchar(300)) as name,
  convert(varchar(19), f.[date], 120) as start,
  convert(varchar(19), f.[dtend], 120) as finish,
  cast(case when isnull(f.[online], 0) = 1 and f.[city] is null then 'Online'
            else stuff(isnull(', ' + nullif(f.[location], ''), '') + isnull(', ' + nullif(f.[city], ''), '')
                       + isnull(', ' + nullif(f.[region], ''), ''), 1, 2, '') end as varchar(300)) as place,
  cast(f.[status] as varchar(40)) as status,
  (select count(*) from [form.response] fr where fr.[form] = f.[id] and fr.[cancelled] is null) as n
from grants g
join [form] f on cast(f.[realm] as varchar(40)) = g.realm
left join [form] fp on fp.[id] = f.[parent]
where f.[date] >= dateadd(day, -60, getdate()) and isnull(f.[archived], 0) = 0
union all
select 'mailing', cast('campus:' + g.code as varchar(40)),
  cast(m.[id] as varchar(40)),
  cast(coalesce(m.[summary], m.[subject]) as varchar(300)),
  convert(varchar(19), m.[activated], 120),
  convert(varchar(19), m.[deactivated], 120),
  null,
  cast(case when isnull(m.[draft], 0) = 1 then 'Draft'
            when isnull(m.[active], 0) = 1 and isnull(m.[ongoing], 0) = 1 then 'Running'
            when isnull(m.[active], 0) = 1 then 'Scheduled'
            else 'Not running' end as varchar(40)),
  (select count(*) from [message] ms where ms.[mailing] = m.[id] and ms.[delivered] is not null)
from grants g
join [message.mailing] m on cast(m.[realm] as varchar(40)) = g.realm
where isnull(m.[archived], 0) = 0
  and (m.[updated] >= dateadd(day, -365, getdate()) or m.[activated] >= dateadd(day, -365, getdate())
       or (isnull(m.[active], 0) = 1 and isnull(m.[ongoing], 0) = 1))
