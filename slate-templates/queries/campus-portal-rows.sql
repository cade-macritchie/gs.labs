-- Slate Custom SQL query "campus_rows" for the Directors Portal (portal campus_portal, Output Node campus_rows).
-- See slate-templates/wrappers/campus-portal-wrapper.liquid.html for the columns and who sees what.
--
-- Written from the tables the Teaching Site hub queries already use
-- (IA/teaching-sites/slate/teaching_sites_feed.sql: [dataset.row], [field], [entity], [person]) and the Enrollment
-- Hub's hub_rows access check ([role.user] + [role] "Record Access" scoped to a population).
--
-- ONE PLACEHOLDER to replace when pasting into Slate: __ADMIN_EMAIL__ (the Slate login email of the
-- administrator who should see every scope, the same bypass hub_rows has). The repo is public, so the
-- address is not committed. Leave it as is and the bypass matches nobody.
--
-- Access check (confirmed against Slate 2026-12-17). A user holds a scope when their Record Access role is
-- scoped to that population (Database > User Permissions, "Current Roles" line):
--   Campus directors      Record Access (Campus - AZC|BAC|PNWC|RMC - All Students)
--   Bilingual directors   Record Access (Chinese-English | Korean-English Bilingual Record Set)
-- Campus ONT (Campus - ONT - All Students, 6,000+ students) is deliberately NOT granted here: nobody asked
-- for it. Add a row to `scopes` to turn it on.
-- Campus scope shows the students who are in that campus population (the very population the grant is
-- scoped to, so grant and membership cannot disagree) and every course they are registered for.
-- Program scope shows only registrations in sections whose J1 Institutional Division (field
-- section_program_div) is the program's code: MB = Chinese-English, KB = Korean-English.
-- It FAILS CLOSED: a user with none of these roles (and not the admin) gets no rows at all.
--
-- Tested in Slate 2026-12-17 by swapping @identity for a user id (the query as saved uses @identity):
--   admin -> all six scopes; Campus Director AZC -> campus:AZC only; PNWC director -> campus:PNWC only;
--   Korean-English director -> program:KB only (every row division KB); an unknown id and a staff user with no
--   scoped Record Access -> 0 rows. Running the query from the admin side (no portal) returns 0 rows because
--   @identity is empty there: that is normal, test through /portal/campus_portal.
--
-- Course Sections dataset e928c0c9-f0f7-4883-a524-bc7204b10cc1 (fields section_teaching_site, cs_course_code,
-- cs_section, cs_term_code, cs_title, cs_instructor, cs_credits, section_program_div);
-- Course Enrollments entity 345d0fd8... (ce_reg_status, ce_section related -> the section row).

with cfg as (
  select cast('__ADMIN_EMAIL__' as varchar(200)) as admin_email
),
-- ------------------------------------------------------------------ access
-- One row per scope the signed-in user holds. scope_type 'campus' or 'program'.
scopes as (
  select * from (values
    ('campus',  'AZC',  'abd80e85-09bc-4a87-8464-a34dd1c7ec2e'),   -- Campus - AZC - All Students
    ('campus',  'BAC',  '7c99a8f4-bb9d-4b46-b18d-e48ff7358867'),   -- Campus - BAC - All Students
    ('campus',  'PNWC', 'f0524e83-f0dd-4da3-a450-4e2bfbf4980a'),   -- Campus - PNWC - All Students
    ('campus',  'RMC',  '25461a36-4e3d-41b3-b746-6aff917c7593'),   -- Campus - RMC - All Students
    ('program', 'MB',   '26bc7495-d464-49cc-9ae9-286128cb118b'),   -- Chinese-English Bilingual Record Set
    ('program', 'KB',   'c0b94ab6-949c-4b19-8e0a-26d9bf5134ef')    -- Korean-English Bilingual Record Set
  ) v(scope_type, code, pop)
),
grants as (
  select s.scope_type, s.code, s.pop
  from scopes s
  where exists (
          select 1 from [role.user] ru join [role] r on r.[id] = ru.[role]
          where ru.[user] = @identity and r.[name] = 'Record Access'
            and cast(ru.[population] as varchar(40)) = s.pop)
     or exists (
          select 1 from [user] ux
          where ux.[id] = @identity and ux.[email] = (select admin_email from cfg))
),
-- ------------------------------------------------------------------ sections
sec as (
  select dr.[id] as sid, cast(dr.[key] as varchar(80)) as section_key,
    max(case when f.[field]='section_teaching_site' then cast(f.[value] as varchar(40)) end) as site,
    max(case when f.[field]='cs_course_code' then cast(f.[value] as varchar(40)) end) as course,
    max(case when f.[field]='cs_section' then cast(f.[value] as varchar(20)) end) as section_no,
    max(case when f.[field]='cs_term_code' then cast(f.[value] as varchar(20)) end) as term,
    max(case when f.[field]='cs_title' then cast(f.[value] as varchar(200)) end) as title,
    max(case when f.[field]='cs_instructor' then cast(f.[value] as varchar(120)) end) as instr,
    max(case when f.[field]='cs_credits' then cast(f.[value] as varchar(10)) end) as credits,
    -- literal field key: Slate rejects a subquery inside max(...) ("Cannot perform an aggregate function ...")
    max(case when f.[field]='section_program_div' then upper(ltrim(rtrim(cast(f.[value] as varchar(10))))) end) as div
  from [dataset.row] dr join [field] f on f.[record]=dr.[id]
  where dr.[dataset]='e928c0c9-f0f7-4883-a524-bc7204b10cc1'
  group by dr.[id], dr.[key]
),
enr as (
  select e.[record] as pid,
    max(case when f.[field]='ce_reg_status' then cast(f.[value] as varchar(10)) end) as reg_status,
    max(case when f.[field]='ce_section' then lower(cast(f.[related] as varchar(40))) end) as sec_id
  from [entity] e join [field] f on f.[record]=e.[id]
  where lower(cast(e.[entity] as varchar(40))) like '345d0fd8%'
  group by e.[id], e.[record]
),
-- J1 teaching-site code -> name (from the Teaching Site portals' NAMES map; extend as codes are mapped)
site_names as (
  select * from (values
    ('AZCG','Casa Grande'),('AZLH','Lake Havasu'),('AZSV','Sierra Vista'),('CAFR','Fresno'),
    ('CAKC','Kern County'),('CASD','San Diego'),('CASJ','San Joaquin Valley'),
    ('COFC','Northern Colorado'),('FIATS','Finland - Agricola'),('UTSLC','Salt Lake City')
  ) v(code, name)
),
regs as (
  select g.scope_type, g.code as scope_code,
    p.[id] as pid, p.[ref], p.[first], p.[last], p.[email], p.[status] as person_status,
    s.term, s.section_key, s.course, s.title, s.section_no, s.instr, s.credits, s.site, s.div,
    e.reg_status,
    (select top 1 f2.[value] from [field] f2 where f2.[record]=p.[id] and f2.[field]='sis_id') as sis,
    -- current degree from J1 (person field Degree_Current, a prompt): the same value Queryomatic's
    -- per_degree_current returns (prompt short code, else its value). In practice the full degree
    -- name, e.g. "Master of Divinity"; blank for a few students (the page shows "Not recorded")
    (select top 1 coalesce(lp3.[short], lp3.[value]) from [field] f3
       join [lookup.prompt] lp3 on lp3.[id]=f3.[prompt]
     where f3.[record]=p.[id] and f3.[field]='Degree_Current') as prog
  from grants g
  join enr e on 1=1
  join sec s on lower(cast(s.sid as varchar(40)))=e.sec_id
  join [person] p on p.[id]=e.pid
  where
    -- campus grant: the student is in the campus population; every course they are registered for comes with them
    (g.scope_type='campus' and exists (
        select 1 from [population] po
        where po.[record]=p.[id] and cast(po.[population] as varchar(40))=g.pop))
    -- program grant: only registrations in sections whose division code is the program's (MB / KB)
    or (g.scope_type='program' and s.div=g.code)
)
select 'me' as k, cast(g.scope_type+':'+g.code as varchar(40)) as scope,
  null as rid, null as ref, null as sis, null as name, null as email, null as status, null as term,
  null as section_key, null as course, null as title, null as section, null as instr, null as credits,
  null as reg, null as site, null as sname, null as div, null as prog
from grants g
union all
select 'reg', cast(r.scope_type+':'+r.scope_code as varchar(40)),
  cast(r.pid as varchar(40)), cast(r.[ref] as varchar(40)), cast(r.sis as varchar(40)),
  cast(ltrim(rtrim(coalesce(r.[first],'')+' '+coalesce(r.[last],''))) as varchar(200)),
  cast(r.[email] as varchar(200)), cast(r.person_status as varchar(60)), cast(r.term as varchar(20)),
  cast(r.section_key as varchar(80)), cast(r.course as varchar(40)), cast(r.title as varchar(200)),
  cast(r.section_no as varchar(20)), cast(r.instr as varchar(120)), cast(r.credits as varchar(10)),
  cast(r.reg_status as varchar(10)), cast(r.site as varchar(40)),
  cast((select top 1 n.name from site_names n where n.code=r.site) as varchar(100)), cast(r.div as varchar(10)),
  cast(r.prog as varchar(120))
from regs r
