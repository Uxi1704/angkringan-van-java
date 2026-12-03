# Angkringan Nusantara — Mobile

Flutter mobile app for Android and iOS, intended for Owner and assigned Cashier accounts across VANJAVA65 and ARJUNA85.

## Brand

- Store/display name: **Angkringan Nusantara**.
- App identity: a Javanese wayang silhouette combined with an angkringan cart.
- Master vector artwork: `assets/branding/angkringan-nusantara.svg`.
- Official stall identities remain separate and unchanged: `logo-vanjava65.jpg` and `logo-arjuna85.jpg`.
- Visual direction: dark wood, charcoal, maroon, antique gold, ivory paper, and restrained Javanese ornament motifs.

The CI workflow rasterizes the vector master into a 1024px PNG and generates Android/iOS launcher icon assets. The Android and iOS display names are set to **Angkringan Nusantara**. The existing Flutter package identifier is intentionally retained to avoid breaking app identity and future update continuity.

## Environment and safety

The mobile QA workflow uses only these GitHub Actions repository secrets:

- `SUPABASE_QA_URL`
- `SUPABASE_QA_ANON_KEY`

This branding preparation does not add Production credentials, service-role keys, database migrations, or Production deployments. QA remains the only configured backend until a separately reviewed release plan is approved.

## Existing mobile workflows

- Owner and Cashier authentication and role routing.
- Owner dashboard for both stalls; Cashier access scoped to assigned stall.
- POS, menu catalog, cart, checkout, inventory, stock history, transaction history, reporting/CSV export, and cashier assignment.
- Official VANJAVA65 and ARJUNA85 logos remain available for stall-specific identification.

## CI artifacts

- Android debug APK for QA.
- Unsigned iOS build for compilation validation.

These are QA artifacts, not a signed Play Store release. A separate Production configuration, release signing, AAB build, privacy/data-safety review, and Play Console testing are still required.
