# GS Labs Slate Gateway — Setup

This Worker (Cloudflare service name `gs-labs-slate-gateway`, formerly
`slate-query-tool`) does two jobs:

1. **Queryomatic** — the AI-assisted admissions-export tool's own backend
   (options.md refresh/generate/run flows).
2. **Slate portal proxy** (`/api/slate/*`) — the Slate credentials used by
   `slate-templates/wrappers/*.liquid.html` live here as secrets, so nothing
   is hardcoded in a wrapper file or shipped to a browser. Every route is a
   parameter set over the same maindb query Queryomatic runs, except
   `portal-options`, which reads the prompts query. See "Slate portal proxy
   routes" below.

Two pieces: this Cloudflare Worker (holds your secrets, calls Slate + Anthropic)
and a static page (goes on GitHub Pages).

## 1. Deploy the Worker

```bash
npm install -g wrangler
wrangler login

cd tools/queryomatic
wrangler kv namespace create OPTIONS_CACHE
# paste the returned id into wrangler.toml under [[kv_namespaces]]

wrangler secret put SLATE_TOKEN_PROMPTS
wrangler secret put SLATE_TOKEN_MAINDB
wrangler secret put ANTHROPIC_API_KEY
wrangler secret put GITHUB_TOKEN

# The two Slate query URLs (each includes that query's id) — moved here from
# wrangler.toml [vars] because vars are committed in plaintext. Between them
# they back every route: the maindb query serves Queryomatic and all but one
# of the /api/slate/* portal routes, the prompts query serves the rest.
wrangler secret put SLATE_OPTIONS_URL
wrangler secret put SLATE_QUERY_URL

# Shared gateway key — see "Gateway key" below. Set it only AFTER every
# portal view in Slate has its key snippet, or those portals stop loading.
wrangler secret put PORTAL_KEY

wrangler deploy
```

## Slate portal proxy routes

Each route below whitelists only the query-string parameters its wrapper
actually sends, checks `Origin`/`Referer` against the `PORTAL_ORIGIN` var
(`https://enroll.gs.edu` — where the wrapper's `<script>` actually executes,
*not* `ALLOWED_ORIGIN`, which is GitHub Pages), and applies a 60
requests/IP/minute limit using the `RATE_LIMITER` Rate Limiting binding. (It
used to be a KV counter, but that cost one KV write per request, and the Check-In
print station's 2.5s polling alone blew past Workers Free's 1,000 writes/day.)

| Route | Query | Used by | Allowed params |
| --- | --- | --- | --- |
| `GET /api/slate/teaching-site-people` | maindb x3 + prompts | Teaching Sites | `term`, `year`, `site` |
| `GET /api/slate/teaching-site-trend` | maindb x9 (Student per period) | Teaching Sites (semester trend charts) | none; cached 1h |
| `GET /api/slate/regional-campus-people` | maindb x(campuses x stages) + prompts | Regional Campus | `campus`, `term`, `year`, `status` |
| `GET /api/slate/pipeline-people` | maindb x2 + prompts | Pipeline Overview | `status`, `term`, `year` |
| `GET /api/slate/portal-options` | prompts | (all three above, via the route) | (none) |
| `GET /api/slate/records` | maindb | Record Lookup, Enrollment Events | `status`, `year`, `term`, `teachingsite`, `first`, `last`, `first_prefix`, `last_prefix`, `sisid`, `alt_form_type` |
| `GET /api/slate/additional-applications` | maindb | Record Lookup | `sisid` |
| `GET /api/slate/teaching-site-counts` | maindb | (none) | `status`, `year`, `term`, `site` |
| `GET /api/slate/inquiries` | maindb | (none) | `campus`, `teachingsite`, `person_created_date_start`, `person_created_date_end` |
| `GET /api/slate/regional-campus-records` | maindb | (none) | `campus`, `term`, `year` |
| `GET /api/slate/checkin-search` | `checkin_event_registrants` (not maindb) | Check-In (`tools/checkin/`) — last-name lookup | `form_title`, `last` |
| `GET /api/slate/event-email-check` | `event_registrant_email_check` (not maindb) | Event registration forms' own scripts | `form_title`, `email` |
| `GET /api/slate/event-breakout-counts` | `event_breakout_counts` (not maindb) | Event registration forms' own scripts | `form_title` |
| `GET /api/slate/checkin-qr-image` | (proxies a Slate-rendered PNG, not maindb) | Check-In (`tools/checkin/`) | `url` (validated against `CHECKIN_QR_IMAGE_PATTERN`) |

The last three (before `checkin-search`) have no caller since the portal
rebuild and are kept only for ad-hoc use. Nothing should be built on them.

`checkin-search` is different from every other `/api/slate/*` route: it's
called directly from `tools/checkin/`'s own script running on GitHub Pages
(and on volunteers' tablets), not from a Slate wrapper's inline `<script>`
running on `enroll.gs.edu`. It therefore checks `Origin`/`Referer` against
`ALLOWED_ORIGIN` instead of `PORTAL_ORIGIN`, and instead of `PORTAL_KEY` it
needs the `CHECKIN_KEY` passcode in an `X-Checkin-Key` header (refused with
503 while `CHECKIN_KEY`, `SLATE_CHECKIN_QUERY_URL` or `SLATE_TOKEN_CHECKIN`
is unset). Since 2026-10-27 it no longer reads maindb: it runs its own
`checkin_event_registrants` query and returns only `id`, `name` and
`church` per match (25 at most). See "CHECK-IN LAST-NAME LOOKUP" in
`worker.js` and "Look up by last name" in `tools/checkin/README.md` for why
and for the query's exact setup.

`event-email-check` is the other exception: an event's individual
registration form's own Custom Script calls it on `enroll.gs.edu` to stop a
group leader registering several people under one email (a reused email
matches the same Slate person, so the second registration overwrites the
first). It checks `PORTAL_ORIGIN` and the rate limit but needs no key, since
the public form can't hold one, and answers only `{ "registered": true|false }`.
It runs its own `event_registrant_email_check` query (Slate query id
`3ebc59ad-3ee5-43b6-8fba-f9f765803d08`, folder **ai**; Form Response base,
custom SQL filter: the event form whose `[form].[summary]` is `@form_title`
and `[date] is not null`, active registrations, person email = `@email`). With either secret unset it returns 503 and the
form lets the registrant submit. The form side is the "EVENT DUPLICATE EMAIL
CHECK" block in `local.files.misc/BTC/ind-registration.js` (built for BTC
2027, 2026-10-27).

`event-breakout-counts` works the same way (origin + rate limit, no key) and
answers only `{ "counts": { "session_a": { "<talk>": n } } }`, so the form can
mark talks at their cap "(Full)". Slate has no per-option limit on select
fields, so this is the cap, and it's soft: two people submitting at once can
both get the last seat. Its query `event_breakout_counts` (query id
`9e86303d-de3b-4ca0-9398-f5975e402187`, folder **ai**) is a copy of the email
check's without the email filter: one row per active registration, exports
`reg_id`, `session_a` and `session_b` (Custom SQL
`(select [value] from dbo.getFormResponseTopTable(fr__JID_.[id], 'session_a'))`).
The Worker counts every export except `reg_id`, so more time slots just need
more exports. The caps live in the form, in the "BTC BREAKOUT CAP" block of
`local.files.misc/BTC/ind-registration.js` (built 2026-10-30).

**All three serve every conference.** Each call names the event's registration
form by its exact Slate title (`form_title`), and each query matches only
that form, so a new conference needs no new query, token or secret: the
check-in devices are given the form's title, and the email-check block is
pasted into the new form with its title. A blank or unknown title matches
nobody. Both queries must stay limited to event registration forms, since
`form_title` comes from the caller. (Until 2026-10-28 these were
`checkin_btc_registrants` and `btc_registrant_email_check`, pinned to the
BTC 2027 form and still in Slate, unused, with `SLATE_BTC_EMAIL_QUERY_URL`/`SLATE_TOKEN_BTC_EMAIL` and a
`/api/slate/btc-email-check` route.)

```bash
wrangler secret put SLATE_CHECKIN_QUERY_URL     # checkin_event_registrants web service URL
wrangler secret put SLATE_TOKEN_CHECKIN         # that query's token
wrangler secret put CHECKIN_KEY                 # passcode the check-in staff type once per device
wrangler secret put SLATE_EVENT_EMAIL_QUERY_URL # event_registrant_email_check web service URL
wrangler secret put SLATE_TOKEN_EVENT_EMAIL     # that query's token
wrangler secret put SLATE_BREAKOUT_QUERY_URL    # event_breakout_counts web service URL
wrangler secret put SLATE_TOKEN_BREAKOUT        # that query's token
```

Route parameter names that differ from the maindb query’s own are renamed by
`MAINDB_PARAM_ALIASES` in `worker.js` (`site` → `teachingsite`, `campus` →
`campus_assigned`); everything else passes through unchanged, and blank values
are dropped rather than sent as `""`.

### What maindb’s parameters actually mean

Verified against the live query. Getting these wrong is the difference between
a portal showing real numbers and a portal showing zero.

- **`term` and `year` filter on the APPLICATION’s term and year.** A person
  with no application matches neither, so `status=Inquiry&term=Fall&year=…`
  returns **0 rows, always** — it asks for inquiries whose application is for
  Fall, and an inquiry has no application. A portal that wants a period-scoped
  funnel must query its pre-application stages separately, without
  `term`/`year`.
- **`person_created_date_start` / `person_created_date_end` are how you
  scope a pre-application stage to a period.** They filter on when the PERSON
  record was created, which is the only anchor in time an inquiry or prospect
  has. The period windows live in `PERSON_CREATED_WINDOWS` in `worker.js` and
  tile the population exactly (2,256 + 46 + 0 = 2,302, the all-time inquiry
  count). Dates are M/D/YYYY. Send no bound rather than an empty string --
  the field is Date-typed and rejects `""`.
  (These returned nothing before 2026-09-21; the query has since been changed
  on the Slate side, so re-probe before trusting an old note about them.)
- **Degree columns:** `app_degree` (the first application's degree, added 2026-10-12), `per_degree_current` (enrolled degree) and `per_degree_interest` (from the RFI).
- **Campus is a column now** (`per_campus_assigned`, added 2026-10-12). Regional Campus could group by it instead of asking for each campus by name; it hasn't been switched over.
- **The output columns are not fixed.** The query has been observed returning
  its `app_*` block (`app_term`, `app_year`, `app_status`, …) on one day
  and only `app_decision_code` on another, and passing `teachingsite` narrows
  the column set as well. Never build a portal on a client-side filter over a
  column a parameter could take away — filter with parameters, and read only
  the `per_*` columns, which have been stable.
- **One row per person**, not per application (5,837 rows, 5,837 distinct
  `per_url`), so counting rows is counting people.
- **The check-in portal's QR field is `per_qr_url`, and it's a URL, not a
  code.** `tools/checkin/` reads `per_qr_url` off each row; its value is a
  link to a PNG Slate already renders
  (`https://enroll.gs.edu/register/mobile?id=<guid>&cmd=barcode&type=person`),
  which the checkin-qr-image route (below) re-serves with CORS headers so
  the page can print it. If it comes back blank, check that the maindb
  query's export list includes it — the Worker passes columns through
  unchanged, so there's nothing to fix here if Slate isn't sending the
  field.
- **A maindb filter can be added as an actual filter/prompt on one specific
  query without affecting any other query that shares the same export
  columns** — worth knowing if you're debugging why a parameter that
  "should" work returns nothing. Confirmed 2026-09-22 while testing a
  since-abandoned scan-lookup feature for Check-In: an unconfigured filter
  parameter is silently ignored (returns the whole unfiltered population,
  same as any unrecognized parameter) rather than erroring, which looks
  identical to "no matching rows" from the caller's side. `tools/checkin/`
  no longer uses this — see its README — but the same gotcha applies to any
  future maindb filter: check whether it's configured on the specific query
  behind `SLATE_QUERY_URL`, not just present as an export column, before
  assuming the Worker/route is at fault.

### The three portal funnel routes

Teaching Sites, Regional Campus and Pipeline Overview all draw the same shape:
a population split by person status, narrowed to a period, grouped by some
affiliation. They share the helpers under PORTAL FUNNELS in `worker.js`,
which fetch each stage with the parameters that stage can answer to:

    pre-application (Inquiry, Prospect)   status + person_created_date_start/end
    application     (Applicant, Student)  status + term + year

What differs between them is how the grouping field is reached:

- **Teaching Sites** -- `per_teachingsite` is returned on every row, so each
  stage is fetched once, unscoped, and rows without a site are dropped in the
  worker. 3 Slate calls.
- **Pipeline Overview** -- `per_pipeline` is returned too, so the same trick
  applies. Its comparison totals come from one unparameterized call tallied by
  status rather than four status calls returning the same rows. 2 Slate calls.
- **Regional Campus** -- the campus exists only as the `campus_assigned`
  PARAMETER, never as a column, so there is nothing to group by. Each campus is
  asked for by name and the answer is stamped onto its rows. Worst case (every
  campus, every status) is 8 x 4 = 32 calls, under Cloudflare’s 50-subrequest
  cap; picking a campus or status cuts it sharply. `campus_assigned` partitions
  the population exactly -- the campuses sum to the full 5,837 -- so nothing is
  lost or double-counted. Hawaii and Boston really are 0.

Every result is cached in KV for five minutes, keyed by the filter combination.
Each portal makes one request and derives its counts, bars, funnel and
drilldown tables from the response.

### Portals still on Liquid

**Funnel Overview** and the two event portals cannot move to maindb yet:

- Funnel Overview needs "awaiting approval" and "admitted". maindb returns
  `app_decision_code` (values `DF`/`WT`/`AT`/`DN`/`WD`/`ADP`, blank for 608
  of 751 applicants) with no dictionary, and neither it nor `app_status` is a
  parameter. Its F-1 list needs a flag maindb no longer returns.
- Enrollment Events and Advancement and Student Life Events need event titles and a working
  event-type filter. maindb has neither.
**Adding a new Slate query to a portal:** never hardcode a query `id`/`h` in a
wrapper file. Add a route in `worker.js` that calls `handleSlateProxyRoute`
with an explicit parameter whitelist, then point the wrapper at
`${workerBase}/api/slate/<route>` instead of `enroll.gs.edu`. Prefer another
parameter set over the maindb query to standing up a new Slate query.

Set these via `wrangler secret put` (see above) rather than `wrangler.toml`,
since `wrangler.toml`'s `[vars]` are committed in plaintext:
- `SLATE_QUERY_URL` — the query that returns the actual export data
- `SLATE_OPTIONS_URL` — a separate Slate query that returns the valid
  values for term/year/status/etc. (the "prompt" endpoint)

Edit `wrangler.toml` for the non-secret vars:
- `ALLOWED_ORIGIN` — your GitHub Pages URL, e.g. `https://yourorg.github.io`
- `PORTAL_ORIGIN` — the Slate portal origin the `/api/slate/*` routes accept
  requests from, e.g. `https://enroll.gs.edu`

The main Slate query and Queryomatic currently share this parameter contract:

- Person identity: `first`, `last`, `sisid`
- Academic and enrollment: `term`, `year`, `status`, `pipeline`, `teachingsite`, `campus_assigned`, `program`
- Application: `app_code`, `app_createddate_start`, `app_createddate_end`
- Person record: `person_created_date_start`, `person_created_date_end` (the model returns `YYYY-MM-DD`; the Worker converts to `M/D/YYYY`, and blank date bounds are omitted rather than sent as `""`)
- Alternate form population: `alt_form_type` (checks only one form response per person; the `event_*` filters replace it)
- Application detail: `app_status`, `app_round`, `app_f1`, `app_submitted_start`/`_end`, `app_decision_date_start`/`_end`
- Inquiry/RFI detail: `degree_interest`, `academic_interest` (contains), `entry_term`, `entry_year`, `marital_status`
- Events: `event_title` (contains), `event_date_start`/`_end`, `event_attended` (`1`). They apply together: a person matches when one registration that isn't Cancelled, Declined or Saved for Later satisfies every event filter that's set (`event_filters` in Slate, a formula over a nested count).
- Address: `postal` (added 2026-11-09): comma-separated 5-digit ZIPs, a Custom SQL filter on the primary address (`[address]` with `rank_overall = 1`), comparing `left(postal, 5)` against the list. Exports added the same day: `per_postal` and `per_ref` (Custom SQL on `p__JID_`), and `app_ref`, a copy of the `app_url` export with Format Type "Formula / Custom SQL" `(select [ref] from [application] where [id] = try_convert(uniqueidentifier, right(@val, 36)))`, so it follows the same first-application join as the other `app_*` columns.

`/api/run` sends every date parameter as `M/D/YYYY` (all are typed `date` in Slate except `app_createddate_end`, which is `string`). `/api/run` moves a `YYYY-MM-DD` `_end` bound forward one day, because every maindb date filter compares `@end > field` and would otherwise drop the end day.

**Adding a maindb filter in Slate** (query `all_people`): declare the parameter under **Edit Web Service** first (`<param id="x" type="string" />`), or saving the filter fails. Then copy an existing formula filter such as `campus_assigned`, change the formula to `((@x is null) or (@x = '') or (@x = @v_x))`, and swap its export for the field, renamed to `v_x`. Check that Matching Rows is unchanged with the parameter blank.

**`first_prefix`** and **`last_prefix`** (Record Lookup's partial name matches, added 2026-11-06) are "begins with" filters built by copying the `first` and `last` filters, with the formula `((@first_prefix is null) or (@first_prefix = '') or (@Person-First like @first_prefix + '%'))` (and the same with `last_prefix` / `@Person-Last`). They use the legal first and last name, not the preferred name. `first` and `last` stay exact. The Worker keeps only letters, spaces, apostrophes and hyphens (so a caller can't send `%` and get the whole population), drops a prefix under 3 letters, and also filters the returned rows by `per_first` / `per_last`, in case Slate ever stops declaring a parameter and ignores it.

Columns added 2026-10-12: `per_first`, `per_last`, `per_preferred`, `per_campus_assigned`, `per_created_date`, `per_city`/`per_region`/`per_country` (primary address), `per_origin_source` (first origin source), `per_academic_interest`, `per_degree_interest`, `per_entry_term`, `per_entry_year`, `per_marital_status`, `app_submitted_date`, `app_decision_date`, `app_url`, `app_degree`, `app_f1`, `app_count`, `app_missing_mats`, `event_titles`, `event_count`, `event_attended_count`, `event_last_date`. All are subquery or one-to-one exports, so it's still one row per person.

`app_degree_code` (added 2026-11-09): a copy of the `app_degree` export (Export / Applications / Degree) with Export Value set to "Export Value", which returns the degree code (MDIV, MTS, DMIN…) instead of the name.

Keep the `SLATE_QUERY_URL`, the frontend `PARAMS` list, and the Worker's generated JSON schema in sync when adding another parameter. Fixed prompt values belong in `options.md`; free-text identity and date parameters are described directly in the Worker prompt.

The Worker reads and refreshes `tools/queryomatic/options.md` in the consolidated `gs.labs` repository. Its GitHub token therefore needs write access to this repository if administrators will use **Refresh from source**.

`wrangler deploy` prints your Worker URL, e.g.
`https://gs-labs-slate-gateway.yoursubdomain.workers.dev`.

## 2. Deploy the frontend

Open `index.html` and set:

```js
const WORKER_URL = "https://gs-labs-slate-gateway.yoursubdomain.workers.dev";
```

Push this repo to GitHub, enable **Settings → Pages → Deploy from branch**,
and point it at the branch/folder containing `index.html`.

The user and administrator views are available from the tabs in the deployed
single-page app.

## Notes

- **Gateway key.** The Worker URL is public (it's in every wrapper), and an
  Origin/Referer check only stops other websites in a browser — a script can
  send any Origin. So every `/api/slate/*` portal route and Queryomatic's
  `/api/generate`, `/api/run` and `/api/options/refresh` also require the
  `X-GS-Key` header to match the `PORTAL_KEY` secret. The key is never in this
  repo: each Slate portal view has a one-line snippet pasted above its wrapper
  that sets `window.GS_GATEWAY_KEY`, so only signed-in Slate users ever see
  it. The fetch wrappers send it as a header; the BetterQuery wrapper posts it
  into the iframe. While `PORTAL_KEY` is unset nothing is enforced, which is
  what lets the Worker deploy ahead of the Slate changes. Left open on
  purpose: `GET /api/options` (options.md is public anyway),
  `/api/slate/teaching-site-trend` (aggregate counts only), the analytics
  routes, and the Check-In QR image and print-queue routes.
  `/api/slate/checkin-search` doesn't take the gateway key either: it has its
  own `CHECKIN_KEY` passcode, so the gateway key never goes on a check-in
  tablet.
  To rotate: paste a new snippet into every portal view first, then
  `wrangler secret put PORTAL_KEY` with the new value.
- **No filters, no data.** `/api/run`, `/api/slate/records`,
  `/api/slate/checkin-search` and `/api/slate/additional-applications` refuse
  a request whose filters are all blank, since every maindb filter is optional
  and a blank request would return the whole population.

- Your Slate tokens (Queryomatic's two, plus the six behind `/api/slate/*`)
  and Anthropic key live only in the Worker (via `wrangler secret`) — never
  in the frontend, a wrapper file, or the repo.
- The Worker caches the parameter options in KV for 12 hours to cut down
  on Slate calls; call `GET /api/options?refresh=1` to force a refresh.
- Cloudflare's free tier (100k requests/day) comfortably covers a
  medium-size office.
- Before scaling this beyond testing, move off your personal Anthropic
  key onto an org key so usage is billed and rate-limited separately.
