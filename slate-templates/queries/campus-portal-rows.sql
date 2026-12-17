-- Slate Custom SQL query "campus_rows" for the Directors Portal (portal campus_portal, Output Node campus_rows).
-- See slate-templates/wrappers/campus-portal-wrapper.liquid.html for the columns and who sees what.
--
-- DRAFT, NOT RUN IN SLATE. Written from the tables the Teaching Site hub queries already use
-- (IA/teaching-sites/slate/teaching_sites_feed.sql: [dataset.row], [field], [entity], [person], [lookup.prompt]).
-- Three things below are marked CONFIRM; fill them in and test as yourself before anyone else opens the portal.
-- It FAILS CLOSED: until CONFIRM 1 is filled in, `grants` is empty, so the portal returns no rows to anyone.
--
-- CONFIRM 1  grants          copy the access check from the Enrollment Hub's hub_rows query (the
--                            "@identity holds Record Access scoped to population X" part). It must return
--                            one row per scope the signed-in user holds: (scope, scope_type, code).
-- CONFIRM 2  campus_members  how a person is placed in a campus. Below: the "Campus Assigned" person field.
--                            If you scope by the campus record-set POPULATION instead, join that membership
--                            here (same population as the grant in CONFIRM 1) so grant and membership agree.
-- CONFIRM 3  division field  the Course Sections dataset field that carries J1's INSTITUT_DIV_CDE (MB, KB, EB).
--                            feed-B-course-registrations.sql exports it as PROGRAM_DIV; check Slate's
--                            Course Sections source mapping for the field key and put it in `div_field`.
--
-- Known from the Teaching Site hub: Course Sections dataset e928c0c9-f0f7-4883-a524-bc7204b10cc1 (fields
-- section_teaching_site, cs_course_code, cs_section, cs_term_code, cs_title, cs_instructor, cs_credits);
-- Course Enrollments entity 345d0fd8... (ce_reg_status, ce_section related -> the section row).

with cfg as (
  select cast('cs_program_div' as varchar(60)) as div_field            -- CONFIRM 3
),
-- ------------------------------------------------------------------ CONFIRM 1
-- One row per scope the signed-in user holds. scope_type 'campus' or 'program'.
-- code: AZC / BAC / PNWC / RMC / ONT for campus; MB / KB for program.
-- Record set -> scope (fill in the population GUIDs from Populations / Role Based):
--   Arizona Campus Record Set -> campus AZC       Bay Area -> BAC     Pacific Northwest -> PNWC
--   Rocky Mountain -> RMC                         Chinese-English Bilingual -> program MB
--   Korean-English Bilingual -> program KB        (Spanish-English is EB; not requested yet)
grants as (
  select cast(null as varchar(20)) as scope_type, cast(null as varchar(10)) as code
  where 1 = 0                                                            -- fail closed until filled in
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
    max(case when f.[field]=(select div_field from cfg) then upper(ltrim(rtrim(cast(f.[value] as varchar(10))))) end) as div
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
-- ------------------------------------------------------------------ CONFIRM 2
-- Campus of each person. "Campus Assigned" is the person field Queryomatic calls campus_assigned
-- (maindb export per_campus_assigned). Field key and the prompt-value -> code mapping to confirm.
campus_members as (
  select f.[record] as pid,
    case cast(coalesce(lp.[export],lp.[value],f.[value]) as varchar(80))
      when 'Arizona Campus' then 'AZC' when 'Bay Area Campus' then 'BAC'
      when 'Pacific Northwest Campus' then 'PNWC' when 'Rocky Mountain Campus' then 'RMC'
      when 'Ontario Campus' then 'ONT' else null end as code
  from [field] f
  left join [lookup.prompt] lp on lp.[id]=try_convert(uniqueidentifier,f.[prompt])
  where f.[field]='campus_assigned'                                      -- CONFIRM 2 (field key)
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
    (select top 1 f2.[value] from [field] f2 where f2.[record]=p.[id] and f2.[field]='sis_id') as sis
  from grants g
  join enr e on 1=1
  join sec s on lower(cast(s.sid as varchar(40)))=e.sec_id
  join [person] p on p.[id]=e.pid
  left join campus_members cm on cm.pid=p.[id]
  where
    -- campus grant: the student belongs to the campus; every course they are registered for comes with them
    (g.scope_type='campus' and cm.code=g.code)
    -- program grant: only registrations in sections whose division code is the program's (MB / KB)
    or (g.scope_type='program' and s.div=g.code)
)
select 'me' as k, cast(g.scope_type+':'+g.code as varchar(40)) as scope,
  null as rid, null as ref, null as sis, null as name, null as email, null as status, null as term,
  null as section_key, null as course, null as title, null as section, null as instr, null as credits,
  null as reg, null as site, null as sname, null as div
from grants g
union all
select 'reg', cast(r.scope_type+':'+r.scope_code as varchar(40)),
  cast(r.pid as varchar(40)), cast(r.[ref] as varchar(40)), cast(r.sis as varchar(40)),
  cast(ltrim(rtrim(coalesce(r.[first],'')+' '+coalesce(r.[last],''))) as varchar(200)),
  cast(r.[email] as varchar(200)), cast(r.person_status as varchar(60)), cast(r.term as varchar(20)),
  cast(r.section_key as varchar(80)), cast(r.course as varchar(40)), cast(r.title as varchar(200)),
  cast(r.section_no as varchar(20)), cast(r.instr as varchar(120)), cast(r.credits as varchar(10)),
  cast(r.reg_status as varchar(10)), cast(r.site as varchar(40)),
  cast((select top 1 n.name from site_names n where n.code=r.site) as varchar(100)), cast(r.div as varchar(10))
from regs r
