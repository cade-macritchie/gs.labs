# dmin-caspio-sync

Cloudflare Worker that keeps the Caspio DMin review app (Jira IT-229) fed from Slate. It reads two Slate queries through their web service and upserts the rows into Caspio through the REST API. Nothing is written back to Slate.

```
Slate dmin_caspio_applicants --(web service JSON)--> Worker (cron, weekdays every 2h) --(REST)--> Caspio DMin_Applicants
Slate dmin_caspio_references --(web service JSON)-->                                   --(REST)--> Caspio DMin_References
```

## What it does

- **Applicants:** one Caspio row per submitted DMin application, matched on `SlateRefID` (the application's Slate Reference ID). New ones are inserted through the API, so Caspio's Insert trigger creates each one's Draft interview and report rows. Existing ones are updated only on the fields that changed, and those updates stamp `SyncedAt`.
- **References:** one row per submitted "DMin Candidate Reference" form, matched on `SlateFormID`. `ApplicantID` is looked up from `AppSlateRefID` after the applicants run.
- **Slate fields only:** names, contact, birthdate, HasMDiv, SlateStatus, QualifyingGPA, MinistryHistory, Education, and the reference grid. Fields entered in Caspio (EquivalencyScore, CohortID, ReviewStartedAt, the interview, the report) are never touched.
- **Field types:** values are converted to each Caspio field's type, read from the table definition (Yes/No → boolean, Date/Time → ISO, Number).
- Rows aren't deleted from Caspio when they leave the Slate query.
- No PII is logged: the run summary is counts only.

Column logic (how HasMDiv, the averages, etc. are worked out) is in `cmd-centr/dmin-review/SCHEMA.md`.

## Setup (once)

1. **Caspio API profile:** Caspio > Integrations > API profiles > New, with read + write on `DMin_Applicants` and `DMin_References` only. Note the Client ID and Secret.
2. **Slate web service:** on each query (folder `ai`), Edit Web Service = JSON, and Edit Permissions has a grantee of type **Username** (the same Slate login the NSO sync uses), with Display/Run Query. A grantee of type User doesn't work for web services (HTTP 400). Then click the **JSON** link in the query header and pick that Username: copy the full URL shown (it ends in `&h=…`, a per-query key) for the secrets below.
3. **Secrets**, from this folder:
   ```
   npx wrangler secret put CASPIO_CLIENT_ID
   npx wrangler secret put CASPIO_CLIENT_SECRET
   npx wrangler secret put SLATE_IMPORT_USER
   npx wrangler secret put SLATE_IMPORT_PASSWORD
   npx wrangler secret put SLATE_APPLICANTS_URL     # dmin_caspio_applicants web-service URL (with &h=)
   npx wrangler secret put SLATE_REFERENCES_URL     # dmin_caspio_references web-service URL (with &h=)
   npx wrangler secret put ADMIN_KEY      # any long random string; guards /run
   ```
4. `npx wrangler deploy`

## Testing

```
# dry run: reads Slate + Caspio, returns what would change (counts only), writes nothing
curl -H "X-Admin-Key: $ADMIN_KEY" https://dmin-caspio-sync.<subdomain>.workers.dev/run
# write the first 5 applicants (and their references)
curl -X POST -H "X-Admin-Key: $ADMIN_KEY" "https://dmin-caspio-sync.<subdomain>.workers.dev/run?push=1&limit=5"
```

Check the 5 in the Caspio Applicants page: each should have an interview and report, and its references. Then set `ENABLED = "true"` in `wrangler.toml` and redeploy. Until then the cron is a dry run that only logs counts.

## Failure behavior

A Slate or Caspio error throws, so the cron run shows as failed in Cloudflare (Workers & Pages > dmin-caspio-sync > Logs). Re-running is safe, because rows are matched on their Slate keys and unchanged rows aren't written.
