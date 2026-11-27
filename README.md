# IOU – Personal Loan & Debt Tracker

A native iOS offline-first personal loan, borrowing, and split-bill tracking application built with **Swift**, **SwiftUI**, **SwiftData**, **Swift Charts**, **LocalAuthentication**, **Keychain**, and **UserNotifications** using **MVVM** architecture.

## Key Features
- **Biometric & Keychain PIN Lock**: Face ID / Touch ID authentication with salted SHA-256 PIN fallback stored in the iOS Keychain and app-switcher privacy protection.
- **Real-Time Financial Dashboard**: Live net financial position, total lent/borrowed, outstanding receivables/payables, active & overdue counts, Swift Charts breakdown, and repayment progress tracking.
- **Complete IOU Lifecycle**: Create, view, edit, and delete `Lent`, `Borrowed`, and `Split Bill` records with strict `Decimal` validation.
- **Partial & Full Repayments**: Track installment history, prevent overpayments, and automatically transition settlement status (`Pending` → `Partially Paid` → `Settled`).
- **Search, Filter & Sort**: Combined search by person name or description, 8 status/type filters, and 5 sorting modes.
- **Local Notifications**: Upcoming, due-today, and overdue local reminders via `UserNotifications`.
- **Settings & Data Export**: INR (`₹`) default with Indian number formatting (`1,00,000`), multi-currency support, Light/Dark/System themes, and JSON/CSV export.

## Requirements
- Xcode 16+ / iOS 17.0+
- Open `IOU.xcodeproj` in Xcode, select a simulator or physical iPhone, and press **Cmd + R** (or **Cmd + U** to run the 15 XCTest unit tests).
