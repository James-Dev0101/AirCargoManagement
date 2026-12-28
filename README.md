# AirCargo

AirCargo is a Flutter app for recording air waybills and following cargo through delivery. Select **Explore demo** on the sign-in screen to try the workflow. Demo data lives in memory and is discarded when you exit or reload.

## Run locally

This workspace uses Flutter 3.41.6 and Dart 3.11.4. With port 3000 free, run the following commands.

```sh
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 3000
```

Use `flutter run` with a connected Android or iOS device for mobile development. Building for iOS requires macOS and Xcode. The Android build disables incremental Kotlin compilation because the Windows package cache and workspace occupy different drives.

## Supabase

The default client in `lib/main.dart` connects to [Aircargo Management](https://supabase.com/dashboard/project/ghgvfyrnvknsukldwdur) using its publishable key. The migration in `supabase/migrations` has already been applied there. For another project, apply that migration once and supply both `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Never place a secret or service role key in a client build.

### Email setup

1. Check [Authentication URL Configuration](https://supabase.com/dashboard/project/ghgvfyrnvknsukldwdur/auth/url-configuration). Allow `http://localhost:3000/` for local web testing and `com.aircargo.aircargo://auth/` for mobile. Add the exact production web address and set the Site URL before deployment. See [Supabase redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls).
2. Email signup and confirmation are enabled. Use a project team address with the default sender. Configure [custom SMTP](https://supabase.com/docs/guides/auth/auth-smtp) or a Send Email hook for delivery to external users.
3. Create an account and open the confirmation link in the same browser profile or on the device that requested it. Sign in, create a shipment, refresh, and verify the record persists. Test **Forgot password?** with the same device and check the new password works after sign-out.

## Shipment workflow

The optional shipper phone number and multiline address are saved with the individual shipment. Selecting a customer prefills their saved phone number. Changing these details on a waybill leaves the customer profile unchanged.

- Enter a carrier-issued 11-digit air waybill, two distinct three-letter airport codes, the estimated arrival date, shipper, consignee, goods, pieces and weight in kilograms. The flight number is optional. The app checks input formats without consulting an airline or airport registry.
- Move a shipment through Booked → Accepted → In transit → Arrived → Delivered. Cancellation is available before transit. Delivered and cancelled records are read-only.
- Filter by status or overdue arrival, search by waybill or customer, and tap a record to see its timestamped history. Overdue means the expected arrival date has passed in the device’s calendar and the record is still open.
- Each account has private records. The app tracks manually recorded events. It does not reserve carrier capacity, issue air waybills or poll airline systems. Refresh to load changes made on another device.

The shipment workflow takes inspiration from [cargo.one’s booking management](https://help.cargo.one/hc/en-us/articles/28081706311581-Introduction-to-cargo-one). AirCargo uses its own artwork, wing mark and bundled Lottie animation. Icons come from Lucide. The Inter license is in `assets/OFL.txt`.

## Filter records by date

Choose **From** and **To** on a customer profile, in Shipments, or in Activity. Each boundary includes the entire local calendar day. Leave either end blank for an open range, use **Today** for one day, or choose **Reset** to see all dates. Shipment lists use the last update, including edits. Activity uses the time of each status change. Customer shipment counts reflect the range, while loyalty points and tier remain lifetime totals.

## Customers and loyalty

Open **Customers** to search by name, email, phone, or air waybill. The directory combines saved contacts and the shippers and consignees on your waybills. You can save a customer before their first booking. To add details for someone already listed, open the profile and choose **Edit contact**. Use the people icon beside either party in a shipment form to select an existing customer.

Names identify customers within each account. Matching ignores case and extra whitespace. Use distinct names for different people or branches with the same name. A saved name stays fixed to preserve history matching. Phone, email and notes can be changed. A customer listed as both shipper and consignee on one waybill sees it once.

Only the shipper earns 10 points when a shipment reaches Delivered. Open, cancelled and inbound-only records earn zero. The profile calculates lifetime points from current records and shows each award next to its waybill. The thresholds in `lib/domain/customers.dart` are Bronze at 0, Silver at 50, Gold at 100 and Platinum at 250. These tiers track activity and have no cash value or redemption feature.

The customer contacts migration is applied to the connected Supabase project. For a fresh project, apply all files in `supabase/migrations` in order. The rollback test in `supabase/tests/customers.sql` checks contact creation, editing, name uniqueness and account isolation.

## Architecture

| Directory | Responsibility |
| --- | --- |
| `lib/domain` | Accounts, cargo, milestones and repository interfaces |
| `lib/application` | Riverpod providers, allowed transitions and mutation state |
| `lib/data` | Supabase Auth, PostgREST mapping and isolated demo storage |
| `lib/presentation` | Responsive screens, navigation, forms and theme |
| `supabase` | Schema, permission grants, row policies, triggers and database checks |

The server maintains an append-only status history and enforces transition rules. Updates compare the last observed timestamp to prevent silent overwrites. The client fetches records in pages and filters them in memory for this MVP.

## Verify and build

```sh
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build web --no-pub --no-web-resources-cdn
flutter build apk --debug --no-pub
```

The widget tests simulate authentication and shipment actions. Run `supabase/tests/shipments.sql` as database owner in a test project to check isolation, transition enforcement, and history. It rolls back its temporary records. The web bundle is in `build/web`. The Android test APK is in `build/app/outputs/flutter-apk`. Configure production signing and application identifiers before store distribution.
