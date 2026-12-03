# Angkringan Nusantara — Android

Flutter Android application for Owner and assigned Cashier accounts across VANJAVA65 and ARJUNA85.

## Brand

- App/display name: **Angkringan Nusantara**.
- App identity: Javanese wayang combined with an angkringan cart.
- Master vector artwork: `assets/branding/angkringan-nusantara.svg`.
- Official stall identities remain separate and unchanged: `logo-vanjava65.jpg` and `logo-arjuna85.jpg`.
- Visual direction: dark wood, charcoal, maroon, antique gold, ivory paper, and restrained Javanese ornament motifs.

The Android CI workflow generates the 1024px launcher icon from the master SVG and applies the display name **Angkringan Nusantara**. The Flutter package name is intentionally retained for continuity.

## Environments

- QA Supabase project: `vsbceflhuqmvrimghoun`.
- Production Supabase project: `nldakzawqpzycwfxhgiz`.
- The automated development-branch workflow builds a **QA debug APK only** using `SUPABASE_QA_URL` and `SUPABASE_QA_ANON_KEY`.
- Production release must use separate Production URL/publishable key secrets and a persistent Android release keystore. Never put a service-role key in the mobile app.

Production release is intentionally gated until the Production database has the required stock movement schema, cashier-lapak assignment functions, and database-enforced lapak isolation. This app workflow does not deploy or modify the website or Supabase database.

## Included workflows

- Owner and Cashier authentication and role routing.
- Owner dashboard for both stalls; Cashier access scoped to assigned stall.
- POS, menu catalog, cart, checkout, inventory, stock history, transaction history, reporting/CSV export, and cashier assignment.
- Official VANJAVA65 and ARJUNA85 logos remain available for stall-specific identification.

## Distribution

The target is direct Android APK distribution to staff (for example, a private download link or file sharing), not Google Play. A signed release APK should be built with a persistent keystore so future app updates can be installed over the existing app.
