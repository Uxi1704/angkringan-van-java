# Angkringan Van Java — Mobile

Flutter mobile app for Android and iOS. The mobile client uses the existing Supabase QA project only. It does not contain Production credentials or a service-role key.

## Brand and visual direction

The app uses the supplied official VANJAVA65 and ARJUNA85 wayang logos in `assets/branding/`. Its visual language is a modern interpretation of Wayang Nusantara: dark wood, charcoal, maroon, antique gold, ivory paper, and restrained Javanese ornament motifs.

## Configuration

The CI build reads these GitHub Actions repository secrets:

- `SUPABASE_QA_URL`
- `SUPABASE_QA_ANON_KEY`

For local development:

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-QA-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_QA_ANON_KEY
```

Never add Production credentials or a service-role key to the mobile client.

## Implemented mobile workflows

- Existing email/password sign-in and Owner/Kasir role routing.
- Owner dashboard with combined lapak activity and recent orders.
- Kasir POS with menu search, food/drink categories, stock-aware cart, checkout through the existing `place_order` RPC, and shareable receipt text.
- Owner menu management by lapak: add, edit, and deactivate menus.
- Stock adjustment by lapak, respecting the current account's RLS permissions, with movement history.
- Transaction history by date; Owner can edit customer/note information and cancel a completed order through the existing stock-restoration trigger.
- Owner reports for daily, weekly, monthly, and yearly periods, exportable as CSV.
- Owner staff list, cashier lapak assignment, display-name update, and password reset using the existing RPC functions.
- Account and logout screen.

## Data and access boundaries

- Uses the existing QA tables and RPCs: `profiles`, `locations`, `menus`, `orders`, `order_items`, `stocks`, `stock_movements`, `place_order`, `list_staff_with_location`, `assign_kasir_location`, `rename_kasir`, and `reset_kasir_password`.
- Cashier data requests are scoped to the assigned location. Supabase RLS and database RPC authorization remain the actual security boundary.
- This update does not create cashier accounts, run migrations, reset QA data, or access Supabase Production.
- Payment method is not displayed as a choice because the existing order schema does not persist a payment-method field. Checkout follows the existing website RPC behavior.

## CI build

One GitHub Actions workflow run builds:
- Android debug APK, ready for QA device installation.
- iOS debug app bundle without signing, to verify iOS compilation.

The iOS artifact is not an installable IPA or App Store release. Apple signing credentials and release configuration are still required for distribution.
