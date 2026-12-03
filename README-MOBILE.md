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
- Production schema, stock movement history and cashier-lapak RLS are now installed and verified on the Production project. Existing Production transactions and stock quantities were preserved. A private pre-release snapshot is stored in `release_backup_20261203_pre_mobile`.

The signed direct-download Production APK is built by `.github/workflows/mobile-android-production.yml` through manual `workflow_dispatch` on `main`. It requires four GitHub Actions repository secrets for the persistent signing identity: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`. The workflow embeds only the Supabase project URL and public publishable key (never a service-role key). The permanent keystore must be backed up securely and reused for every future APK update. Never put a service-role key in the mobile app. This release workflow does not publish to Google Play or deploy the website/database.

## Included workflows

- Owner and Cashier authentication and role routing.
- Owner dashboard for both stalls; Cashier access scoped to assigned stall.
- POS, menu catalog, cart, checkout, inventory, stock history, transaction history, reporting/CSV export, and cashier assignment.
- Official VANJAVA65 and ARJUNA85 logos remain available for stall-specific identification.

## Distribution

The target is direct Android APK distribution to staff (for example, a private download link or file sharing), not Google Play. A signed release APK should be built with a persistent keystore so future app updates can be installed over the existing app.
