# RentTrack — Flutter MVC

RentTrack is a blue-and-white boarding house billing app for a school project.
This project uses Model–View–Controller (MVC) and keeps the existing Flutter
project name `appdev_finalproject` and platform/application identifiers.

## Run

Open this folder in Android Studio or VS Code, select an Android device or Chrome,
then run:

```text
flutter pub get
flutter run -d chrome
```

Use `flutter run` with an Android device/emulator selected for the phone app.
On Windows, Flutter may request Developer Mode when setting up plugin links.
If dependency setup reports that message, enable Developer Mode
in Windows Settings, then run `flutter pub get` again. The Android SDK/build tools
and Windows desktop toolchain are separate from the MVC source changes.

## MVC structure

```text
lib/
  main.dart                         App entry point
  app.dart                          App theme and root navigation
  models/
    tenant.dart                     Tenant profile and rental rate
    bill.dart                       Original charges, totals, balance and status
    payment.dart                    Payment amount, date and unique identifier
    rent_data.dart                  Immutable data snapshot and sample records
  controllers/
    renttrack_controller.dart       Actions, validation, demo sessions and queries
  views/
    bootstrap_view.dart             Startup/loading/error feedback
    auth/                           Demo account selection
    home/                           Responsive shell and dashboard
    tenants/                        Tenant list and form
    bills/                          Bills, preview, details and payment form
    alerts/                         Due-date reminders
    account/                        Account and demo information
    widgets/                        Shared visual components and form feedback
  services/
    rent_repository.dart            Storage contract used by the controller
    local_rent_repository.dart      JSON persistence with SharedPreferences
  core/
    helpers.dart                    Pure Dart money/date formatting and parsing
  config/
    firebase_config.dart            Firebase and emulator settings
```

**Models** describe the data and calculate a bill's total, payments, remaining
balance and status. They do not depend on Flutter widgets or storage packages.

**Views** display data and collect input. They keep temporary presentation state
such as search text, selected tabs and form fields. They call the controller when
users save a tenant, review/publish a bill or record a payment.

**The controller** validates and coordinates those actions. It provides dashboard
figures, searchable lists and reminder records, asks the repository to save, and
notifies the views only after a successful save. It does not import UI widgets,
use BuildContext or navigate between screens. Widgets listen with AnimatedBuilder.

**The repository** reads/writes the data snapshot. It owns the storage key and JSON
encoding. Injecting the repository into the controller lets Firebase replace the
local implementation later without putting persistence code in the screens.

For example: Create Bill view → controller creates a validated draft → review view
→ controller publishes → repository saves → controller notifies views. Preparing
a preview does not save a bill, and publication checks the rules again.

## Features

- Add, search, edit and deactivate tenants while retaining their old bills.
- Maintain room assignments and monthly rent; published bills retain old rates.
- Create and preview itemized monthly bills, then publish once per tenant/month.
- Record external payments, including installments; reject invalid/overpayments.
- Prevent repeated payment identifiers from adding duplicate installments.
- Filter bills by month, status and search; display payment history and balances.
- Show in-app reminders for unpaid bills due within three days or already overdue.
- Give sample boarders a view of their own bills through the demo account selector.
- Save sample changes locally across app restarts/account switches.
- Use bottom icon navigation on phones and a navigation rail on wider screens.

Sample Ana bill: ₱3,000 rent + ₱450 electricity + ₱150 water = ₱3,600.
An initial ₱2,000 payment leaves ₱1,600. Sample dates are relative to first launch.
Amounts use integer centavos. Payments are records; the app does not transfer money.

## Revenue model

RentTrack would earn revenue from an optional Pro subscription paid by landlords at an illustrative price of ₱149 per month. Basic landlord accounts include tenant management, billing, payment records and reminders. Pro adds monthly reports, calculates electricity from each boarder's meter, and splits the cost of one shared water meter. Boarders can view their bills and payment history without a subscription and continue paying rent and utilities to their landlord. The school prototype demonstrates the upgrade under Account → Landlord plan using a simulated subscription with no real charges.

## Pro utility billing

1. Open **Account → Landlord plan → Utility rates** and save the price per kWh of electricity and per m³ of water.
2. In **Create bill**, select the billing month and open **Set shared water**. Enter the house meter readings once and confirm the boarders sharing the charge. Active boarders without a published bill for the month are selected by default. The app fills in the previous reading from last month's shared meter when available.
3. Select the boarder. With **Calculate electricity from meter** on, enter their previous and current electricity readings. RentTrack fills in the previous reading from last month's bill for the same boarder and room when available.
4. Review and publish. Each included boarder's bill shows their own electricity charge and their share of the common water charge. Once a published bill uses the split, the month’s water readings, rate and participants lock.

Each meter charge is **(current reading − previous reading) × unit rate**, rounded to the nearest centavo. For example, 45 kWh at ₱12 per kWh costs ₱540 for one boarder. A shared water cost of ₱320 split among four boarders adds ₱80 to each bill. If the shares differ by a centavo, the app distributes the remainder so the total is exact. Published bills retain their original readings and rates. Electricity can still be entered manually, and manual water entry is available when the boarder has no saved share for the selected month.

## Firebase

The Android app uses the supplied configuration for `renttrack-e4f1c`. Firebase
Authentication handles email verification, sign-in and password reset. Firestore
stores a private landlord ledger and a read-only bill view for each linked
boarder. The Firebase services and access rules are enabled. Follow the
[Firebase setup guide](FIREBASE_SETUP.md) to run the app and link the first accounts.

The local sample demo is available in Chrome by default and on Android with
`--dart-define=RENTTRACK_MODE=demo`. Existing browser data remains in its original
storage and is separate from the Firestore ledger. Pro upgrades are simulated,
and due-date reminders appear inside the app.

## Checks

```text
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

Tests exercise the controller/repository, exact money values, unsaved previews,
duplicate periods, partial/final payments, retries, failed writes, saved reload,
historical charges, demo filtering, dashboard/reminder queries and responsive UI.
They include the complete preview → publish → record-payment flow and phone
widths of 320/390 px, a tablet width of 768 px and 1.5× text scale.

