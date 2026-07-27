# BillFlow

BillFlow is an offline-first Flutter application for managing customers,
monthly bills, collected income, outstanding balances, and expenses. It also
creates payment receipts and monthly or yearly PDF reports.

## Features

- Customer creation, search, editing, and cascade deletion
- Monthly bills with Varisankhya and Donation income categories
- Paid/unpaid tracking with payment timestamps
- Customer, month, and year filters
- Collection rate and billed/collected/outstanding analytics
- Expense tracking by CHR reference, month, and year
- PDF receipts and income/expense reports
- Fully local storage with no network dependency

## Architecture

The Flutter screens receive a shared `DbService` through Provider. `DbService`
owns typed Hive boxes for customers, bills, and expenses and exposes the CRUD,
filtering, and analytics operations used by the UI. Hive box listenables drive
reactive rebuilds. `PdfService` is responsible for document rendering, saving,
and opening.

The persisted models use stable Hive type and field IDs. New fields must receive
new IDs; existing IDs must never be reused. The bill income category includes a
default value so records written by earlier app versions remain readable.

## Run locally

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Quality checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

PDF files are saved to the platform Downloads directory when available, with
the application documents directory used as a fallback.
