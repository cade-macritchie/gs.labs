// dmin-caspio-sync: Slate DMin applicants + references -> Caspio DMin_Applicants / DMin_References.
//
// Reads two Slate queries through their web service (JSON) and upserts the rows into Caspio through
// the REST API. Inserts go through the API, so Caspio's Insert trigger on DMin_Applicants runs and
// creates each new applicant's Draft interview + report rows. Only rows whose values changed are
// updated, to keep Caspio API calls low. Fields that are entered in Caspio (EquivalencyScore,
// CohortID, ReviewStartedAt, the interview and report) are never sent.
//
// Slate queries (folder "ai"; export names = Caspio field names):
//   dmin_caspio_applicants  one row per submitted DMin application, key SlateRefID
//   dmin_caspio_references  one row per submitted DMin reference form, key SlateFormID
//
// Routes (all need the X-Admin-Key header = ADMIN_KEY secret):
//   GET  /run              dry run: read Slate + Caspio, return counts of what would change
//   POST /run?push=1       apply the changes (add &limit=5 to touch only the first 5 applicants)
// Cron (wrangler.toml): same pipeline; it writes only when the ENABLED var is "true".
//
// Secrets (names only, set with `wrangler secret put <NAME>`):
//   CASPIO_CLIENT_ID, CASPIO_CLIENT_SECRET  Caspio REST API profile: read + write on DMin_Applicants
//                                           and DMin_References
//   SLATE_IMPORT_USER, SLATE_IMPORT_PASSWORD  the Slate web-service username + password (each query
//                                           grants it in Edit Permissions as grantee type "Username")
//   SLATE_APPLICANTS_URL, SLATE_REFERENCES_URL each query's full web-service URL (includes its h= key)
//   ADMIN_KEY                               guards /run

const JSON_HEADERS = { "content-type": "application/json; charset=utf-8" };
const json = (data, status) =>
  new Response(JSON.stringify(data, null, 2), { status: status || 200, headers: JSON_HEADERS });

// Slate-owned fields per table. Everything else in the Caspio tables belongs to Caspio.
const APPLICANT_FIELDS = [
  "SlateRefID", "FirstName", "LastName", "Email", "Address", "Phone", "Birthdate",
  "HasMDiv", "SlateStatus", "QualifyingGPA", "MinistryHistory", "Education",
];
// Slate only fills these when the Caspio value is blank; staff edits in the app are never overwritten.
// (QualifyingGPA: Slate has it only for Gateway graduates; directors type it from the transcript otherwise.)
const FILL_ONLY = new Set(["QualifyingGPA"]);
const REFERENCE_FIELDS = [
  "SlateFormID", "AppSlateRefID", "RefName", "YearsKnown", "Relationship", "SenseOfCall",
  "ReligiousExp", "CharAverage", "NegativeTraits", "PotentialAverage", "MinistryEffect",
  "MinistryPromise", "WantsContact",
];

// ---------- Slate ----------

// `url` is the query's full web-service URL from Slate (query header > Web Service "JSON" link >
// pick the Username service account). It carries a per-grant `h=` key, so it is a secret, and
// it's never logged or returned.
async function slateQuery(env, url, label) {
  if (!url) throw new Error(`Slate ${label} query URL secret is not set`);
  const res = await fetch(url, {
    headers: { Authorization: "Basic " + btoa(`${env.SLATE_IMPORT_USER}:${env.SLATE_IMPORT_PASSWORD}`) },
  });
  if (!res.ok) throw new Error(`Slate ${label} query failed: HTTP ${res.status}`);
  const body = await res.json();
  // Slate's JSON web service returns { row: [...] } and leaves null exports out of a row.
  return Array.isArray(body.row) ? body.row : [];
}

// ---------- Caspio ----------

async function caspioToken(env) {
  const res = await fetch(`https://${env.CASPIO_ACCOUNT}.caspio.com/oauth/token`, {
    method: "POST",
    headers: {
      "content-type": "application/x-www-form-urlencoded",
      Authorization: "Basic " + btoa(`${env.CASPIO_CLIENT_ID}:${env.CASPIO_CLIENT_SECRET}`),
    },
    body: "grant_type=client_credentials",
  });
  if (!res.ok) throw new Error(`Caspio token request failed: HTTP ${res.status}`);
  const body = await res.json();
  if (!body.access_token) throw new Error("Caspio token response had no access_token");
  return body.access_token;
}

function caspio(env, token) {
  const base = `https://${env.CASPIO_ACCOUNT}.caspio.com/integrations/rest/v3/tables`;
  const call = async (method, path, body) => {
    const res = await fetch(`${base}/${path}`, {
      method,
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: "application/json",
        ...(body ? { "content-type": "application/json" } : {}),
      },
      body: body ? JSON.stringify(body) : undefined,
    });
    const text = await res.text();
    if (!res.ok) throw new Error(`Caspio ${method} ${path.split("?")[0]} failed: HTTP ${res.status} ${text.slice(0, 200)}`);
    return text ? JSON.parse(text) : {};
  };
  return {
    // Field name -> Caspio type (STRING, TEXT, NUMBER, INTEGER, DATE/TIME, YES/NO, ...)
    async fieldTypes(table) {
      const body = await call("GET", `${encodeURIComponent(table)}/fields`);
      return Object.fromEntries((body.Result || []).map((f) => [f.Name, normType(f.Type)]));
    },
    async all(table, select) {
      const rows = [];
      for (let page = 1; page <= 50; page++) {
        const qs = `q.select=${encodeURIComponent(select.join(","))}&q.pageSize=1000&q.pageNumber=${page}`;
        const body = await call("GET", `${encodeURIComponent(table)}/records?${qs}`);
        const batch = Array.isArray(body.Result) ? body.Result : [];
        rows.push(...batch);
        if (batch.length < 1000) break;
      }
      return rows;
    },
    insert: (table, rec) => call("POST", `${encodeURIComponent(table)}/records`, rec),
    update: (table, where, rec) =>
      call("PUT", `${encodeURIComponent(table)}/records?q.where=${encodeURIComponent(where)}`, rec),
  };
}

const sqlStr = (v) => `'${String(v).replace(/'/g, "''")}'`;

// Caspio type names vary by API version ("YES/NO", "Yes/No", "DATE/TIME", "Number"...): reduce to
// the four kinds this sync cares about.
function normType(t) {
  const s = String(t || "").toUpperCase();
  if (/YES\s*\/\s*NO|BOOL/.test(s)) return "YES/NO";
  if (/DATE|TIME/.test(s)) return "DATE/TIME";
  if (/INTEGER|AUTONUMBER/.test(s)) return "INTEGER";
  if (/NUMBER|CURRENCY|DECIMAL/.test(s)) return "NUMBER";
  return s || "STRING";
}

// ---------- value conversion ----------

// Slate sends strings; convert to what the Caspio field type expects.
function toCaspio(value, type) {
  if (value === undefined || value === null || String(value).trim() === "") return null;
  const s = String(value).trim();
  if (type === "YES/NO") return /^(yes|true|1|-1)$/i.test(s);
  if (type === "NUMBER" || type === "INTEGER") {
    const n = Number(s);
    return Number.isFinite(n) ? (type === "INTEGER" ? Math.round(n) : n) : null;
  }
  if (type === "DATE/TIME") {
    let m = s.match(/^(\d{1,2})\/(\d{1,2})\/(\d{4})(?:\s+(\d{1,2}:\d{2}:\d{2}))?/);
    if (m) return `${m[3]}-${m[1].padStart(2, "0")}-${m[2].padStart(2, "0")}T${m[4] ? m[4].padStart(8, "0") : "00:00:00"}`;
    m = s.match(/^(\d{4}-\d{2}-\d{2})(?:[ T](\d{2}:\d{2}:\d{2}))?/);
    if (m) return `${m[1]}T${m[2] || "00:00:00"}`;
    return null;
  }
  return s;
}

// Compare a wanted value with what Caspio returned (Caspio returns ISO dates, numbers, booleans).
function same(want, have, type) {
  if (want === null) return have === null || have === undefined || have === "";
  if (have === null || have === undefined) return false;
  if (type === "DATE/TIME") return String(have).slice(0, 19) === String(want).slice(0, 19);
  if (typeof want === "number") return Math.abs(Number(have) - want) < 1e-6;
  if (typeof want === "boolean") return Boolean(have) === want;
  return String(have).replace(/\r\n/g, "\n") === String(want).replace(/\r\n/g, "\n");
}

// Caspio stores the timestamp as given; send Central time so it reads correctly on the pages.
function nowCentral() {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Chicago", year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", second: "2-digit", hour12: false,
  }).formatToParts(new Date());
  const p = Object.fromEntries(parts.map((x) => [x.type, x.value]));
  return `${p.year}-${p.month}-${p.day}T${p.hour === "24" ? "00" : p.hour}:${p.minute}:${p.second}`;
}

// Builds the Caspio record for one Slate row, limited to fields that exist in the Caspio table.
function record(row, fields, types) {
  const rec = {};
  for (const f of fields) if (types[f]) rec[f] = toCaspio(row[f], types[f]);
  return rec;
}

function changed(rec, existing, types) {
  return Object.keys(rec).filter((f) => !same(rec[f], existing[f], types[f]));
}

// ---------- sync ----------

async function sync(env, { push, limit }) {
  const [slateApps, slateRefs] = await Promise.all([
    slateQuery(env, env.SLATE_APPLICANTS_URL, "applicants"),
    slateQuery(env, env.SLATE_REFERENCES_URL, "references"),
  ]);
  const cz = caspio(env, await caspioToken(env));
  const [appTypes, refTypes] = await Promise.all([
    cz.fieldTypes("DMin_Applicants"),
    cz.fieldTypes("DMin_References"),
  ]);
  const missing = [...APPLICANT_FIELDS.filter((f) => !appTypes[f]).map((f) => `DMin_Applicants.${f}`),
    ...REFERENCE_FIELDS.filter((f) => !refTypes[f]).map((f) => `DMin_References.${f}`)];
  if (!appTypes.SlateRefID || !refTypes.SlateFormID || !refTypes.ApplicantID)
    throw new Error(`Caspio tables are missing key fields: ${missing.join(", ") || "ApplicantID"}`);

  let apps = slateApps.filter((r) => r.SlateRefID);
  if (limit > 0) apps = apps.slice(0, limit);
  const appKeys = new Set(apps.map((r) => String(r.SlateRefID)));
  const refs = slateRefs.filter((r) => r.SlateFormID && appKeys.has(String(r.AppSlateRefID)));

  const appSelect = ["ApplicantID", ...APPLICANT_FIELDS.filter((f) => appTypes[f])];
  const refSelect = ["ReferenceID", "ApplicantID", ...REFERENCE_FIELDS.filter((f) => refTypes[f])];
  const existingApps = new Map((await cz.all("DMin_Applicants", appSelect)).map((r) => [String(r.SlateRefID), r]));
  const existingRefs = new Map((await cz.all("DMin_References", refSelect)).map((r) => [String(r.SlateFormID), r]));

  const stamp = appTypes.SyncedAt ? nowCentral() : null;
  const summary = {
    slate: { applicants: slateApps.length, references: slateRefs.length },
    caspioFieldsMissing: missing,
    applicants: { insert: 0, update: 0, unchanged: 0, changedFields: {} },
    references: { insert: 0, update: 0, unchanged: 0, noApplicant: 0, changedFields: {} },
    pushed: push,
  };

  // Applicants first, so new ones have an ApplicantID for their references.
  for (const row of apps) {
    const key = String(row.SlateRefID);
    const rec = record(row, APPLICANT_FIELDS, appTypes);
    const have = existingApps.get(key);
    if (!have) {
      summary.applicants.insert++;
      if (push) await cz.insert("DMin_Applicants", stamp ? { ...rec, SyncedAt: stamp } : rec);
      continue;
    }
    const diff = changed(rec, have, appTypes).filter((f) => !(FILL_ONLY.has(f) && !same(null, have[f], appTypes[f])));
    if (!diff.length) { summary.applicants.unchanged++; continue; }
    summary.applicants.update++;
    diff.forEach((f) => (summary.applicants.changedFields[f] = (summary.applicants.changedFields[f] || 0) + 1));
    if (push) {
      const upd = Object.fromEntries(diff.map((f) => [f, rec[f]]));
      if (stamp) upd.SyncedAt = stamp;
      await cz.update("DMin_Applicants", `SlateRefID=${sqlStr(key)}`, upd);
    }
  }

  // ApplicantID lookup (re-read after inserts so new applicants are included).
  const idBySlate = new Map(
    (push && summary.applicants.insert ? await cz.all("DMin_Applicants", ["ApplicantID", "SlateRefID"]) : [...existingApps.values()])
      .map((r) => [String(r.SlateRefID), r.ApplicantID]),
  );

  for (const row of refs) {
    const key = String(row.SlateFormID);
    const applicantId = idBySlate.get(String(row.AppSlateRefID));
    // In a dry run a new applicant has no ApplicantID yet; count its references as inserts.
    if (applicantId === undefined && push) { summary.references.noApplicant++; continue; }
    const rec = record(row, REFERENCE_FIELDS, refTypes);
    if (applicantId !== undefined) rec.ApplicantID = applicantId;
    const have = existingRefs.get(key);
    if (!have) {
      summary.references.insert++;
      if (push) await cz.insert("DMin_References", rec);
      continue;
    }
    const diff = changed(rec, have, { ...refTypes, ApplicantID: "INTEGER" });
    if (!diff.length) { summary.references.unchanged++; continue; }
    summary.references.update++;
    diff.forEach((f) => (summary.references.changedFields[f] = (summary.references.changedFields[f] || 0) + 1));
    if (push) await cz.update("DMin_References", `SlateFormID=${sqlStr(key)}`, Object.fromEntries(diff.map((f) => [f, rec[f]])));
  }

  return summary;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/run") return json({ error: "not found" }, 404);
    const key = request.headers.get("X-Admin-Key");
    if (!env.ADMIN_KEY || key !== env.ADMIN_KEY) return json({ error: "unauthorized" }, 401);
    const push = request.method === "POST" && url.searchParams.get("push") === "1";
    const limit = Math.max(0, parseInt(url.searchParams.get("limit") || "0", 10) || 0);
    try {
      return json(await sync(env, { push, limit }));
    } catch (err) {
      console.error("dmin-caspio-sync failed:", err.message);
      return json({ error: err.message }, 502);
    }
  },

  async scheduled(event, env) {
    const live = env.ENABLED === "true";
    try {
      const summary = await sync(env, { push: live, limit: 0 });
      console.log("dmin-caspio-sync", live ? "pushed" : "dry run (ENABLED is not true)", JSON.stringify(summary));
    } catch (err) {
      console.error("dmin-caspio-sync failed:", err.message);
      throw err; // marks the cron invocation as failed in Cloudflare
    }
  },
};
