# ExpenseFlow

**ExpenseFlow** is a private, offline-first expense tracker built with Flutter. Track daily spending, manage budgets and ask an on-device AI assistant about your money: your data is stored encrypted on your phone and synced to your account in Cloud Firestore, and the AI assistant runs entirely on your phone.

## Try the app

[![Download APK](https://img.shields.io/badge/Download-Android%20APK-3DDC84?logo=android&logoColor=white&style=for-the-badge)](https://github.com/Amrut-03/expense_flow_app/releases/latest/download/ExpenseFlow.apk)

Download the APK on an Android phone, allow "Install unknown apps" for your browser when asked, and open it. Sign up with any email to get started. All versions are on the [Releases](https://github.com/Amrut-03/expense_flow_app/releases) page.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01_dashboard.png" width="220" alt="Dashboard"/><br/><sub><b>Dashboard</b>: spending and safe-to-spend</sub></td>
    <td align="center"><img src="docs/screenshots/04_ai_assistant.png" width="220" alt="AI assistant"/><br/><sub><b>On-device AI assistant</b> with charts</sub></td>
    <td align="center"><img src="docs/screenshots/03_budgets.png" width="220" alt="Budgets"/><br/><sub><b>Budgets</b> with usage and overspend</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/02_add_expense.png" width="220" alt="Add expense"/><br/><sub><b>Add expense</b>: receipt scan and voice</sub></td>
    <td align="center"><img src="docs/screenshots/05_transaction_details.png" width="220" alt="Transaction details"/><br/><sub><b>Transaction details</b></sub></td>
    <td align="center"><img src="docs/screenshots/06_dark_mode.png" width="220" alt="Dark mode"/><br/><sub><b>Neumorphic dark theme</b></sub></td>
  </tr>
</table>

## Demo

[![Watch the demo video](https://img.shields.io/badge/%E2%96%B6%20Watch-demo%20video%20%281%20min%29-EB7230?style=for-the-badge)](https://github.com/Amrut-03/expense_flow_app/raw/main/docs/demo/expenseflow_demo.webm)

A one-minute walkthrough: dashboard, AI assistant, adding an expense and budgets (WebM, 9.5 MB).

## Features

- **Smart Expense Tracking** - Add expenses in seconds with categories, merchant, payment method (Cash, Card, UPI, Bank Transfer) and notes
- **Recurring Expenses** - Mark rent, EMIs or subscriptions as daily, weekly, monthly or yearly and they are logged automatically
- **Voice Entry** - Say "चहा 20 रुपये" or "petrol 500 cash" in English, Hindi or Marathi; recognised on-device where the phone supports it (online recognition only if you choose it) and parsed into the form
- **Tax Tagging** - Tag 80C / 80D / HRA / 80G / 80E expenses and see a yearly deduction summary with statutory caps
- **Statements & Export** - Monthly PDF statement and Excel-ready CSV export, generated on the phone
- **Multi-currency** - Enter amounts in INR, USD, EUR or GBP; the original amount and exchange rate are kept with each expense
- **Budget Management** - Monthly, quarterly or yearly limits per category, pace alerts, and rollover (carry forward or move unspent money into a savings goal)
- **Receipt Scanning** - Photograph a bill; on-device OCR fills in the total, merchant, date, GST and line items
- **Events & Trips** - Temporary budgets for Diwali, weddings or trips, with trip mode in the trip's own currency
- **Envelope Budgeting** - Optional zero-based mode: give every rupee of income a job and move money between envelopes
- **Shared Budgets & Splits** - Household, roommate or trip groups with a shared budget, equal/custom splits and settle-up suggestions
- **Home Screen Widget** - "Safe to spend today" with one-tap quick add (Android and iOS)
- **Year in Review** - A shareable, on-device "Wrapped" of your spending year
- **On-device AI Assistant** - Chat about your spending with an LLM running locally, grounded in your own data via on-device embeddings (MiniLM + TensorFlow Lite) and a quantised vector index; answers include charts when useful
- **Encrypted at Rest** - All local data is AES-256 encrypted, with the key held in the Android Keystore / iOS Keychain
- **App Lock** - Optional fingerprint, face or device PIN lock
- **Offline First + Cloud Sync** - Works fully offline; syncs to Cloud Firestore when connected, with timestamp-based conflict detection
- **Notifications** - Budget alerts, AI-written weekly digest, bill/EMI reminders, logging reminders at your usual time, actionable "payment detected" notifications and push
- **Multi-language** - English, Hindi and Marathi
- **Neumorphic Design** - Custom soft-UI widgets with light and dark themes

## Tech Stack

- **Framework:** [Flutter](https://flutter.dev/) (stable channel)
- **Architecture:** Clean Architecture (data / domain / presentation per feature)
- **State Management:** [flutter_bloc](https://pub.dev/packages/flutter_bloc)
- **Dependency Injection:** [get_it](https://pub.dev/packages/get_it)
- **Routing:** [go_router](https://pub.dev/packages/go_router)
- **Local Storage:** [Hive](https://pub.dev/packages/hive) (AES-encrypted boxes) + [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) for the key
- **Security:** [local_auth](https://pub.dev/packages/local_auth) for app lock
- **Backend:** [Firebase](https://firebase.google.com/) (Auth, Cloud Firestore, Cloud Messaging)
- **Networking:** [Dio](https://pub.dev/packages/dio) + [connectivity_plus](https://pub.dev/packages/connectivity_plus)
- **AI/ML:** [flutter_gemma](https://pub.dev/packages/flutter_gemma) + [tflite_flutter](https://pub.dev/packages/tflite_flutter)
- **Charts:** [fl_chart](https://pub.dev/packages/fl_chart)
- **Notifications:** [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) + [timezone](https://pub.dev/packages/timezone)
- **UI:** [flutter_animate](https://pub.dev/packages/flutter_animate), [google_fonts](https://pub.dev/packages/google_fonts), [flutter_svg](https://pub.dev/packages/flutter_svg), [flutter_screenutil](https://pub.dev/packages/flutter_screenutil)
- **Internationalization:** `flutter_localizations` + `intl` (gen-l10n)
- **Testing:** `flutter_test` + [mocktail](https://pub.dev/packages/mocktail)

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install), latest stable (Dart SDK `^3.12.2`, see `pubspec.yaml`)
- Android Studio or Xcode, plus an emulator or device
- A Firebase project

### Installation

1. **Clone the repository:**

```bash
git clone https://github.com/Amrut-03/expense_flow_app.git
cd expense_flow_app
```

2. **Install dependencies:**

```bash
flutter pub get
```

3. **Create a `.env` file** in the project root (it is git-ignored and bundled as an asset). Keys read by the app:

```env
API_BASE_URL=
GOOGLE_SERVER_CLIENT_ID=
FIREBASE_PROJECT_ID=
FIREBASE_MESSAGING_SENDER_ID=
FIREBASE_STORAGE_BUCKET=
FIREBASE_API_KEY_ANDROID=
FIREBASE_APP_ID_ANDROID=
FIREBASE_ANDROID_CLIENT_ID=
FIREBASE_API_KEY_IOS=
FIREBASE_APP_ID_IOS=
FIREBASE_IOS_CLIENT_ID=
FIREBASE_IOS_BUNDLE_ID=
```

4. **Set up Firebase:**
   - Run `flutterfire configure` to generate `lib/firebase_options.dart`
   - Place `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`
   - Deploy the security rules: `firebase deploy --only firestore:rules`

5. **Run code generation** (Hive adapters, JSON models):

```bash
dart run build_runner build --delete-conflicting-outputs
```

6. **Run the app:**

```bash
flutter run
```

## Project Structure

```
lib/
├── core/              # DI, router, theme, shared widgets, networking, errors,
│                      # notifications, push, logging, encrypted storage
├── features/
│   ├── ai/            # On-device AI assistant (LLM, embeddings, retrieval, safety)
│   ├── app_lock/      # Biometric / device-PIN app lock
│   ├── auth/          # Email and Google sign-in
│   ├── budget/        # Budget limits and sync
│   ├── categories/    # Per-category transaction views
│   ├── currency/      # Currency selection and exchange rates
│   ├── dashboard/     # Spending overview and charts
│   ├── expense/       # Add / edit / view expenses
│   ├── notifications/ # Inbox, settings, FCM tokens
│   ├── onboarding/    # First-run walkthrough
│   ├── recurring/     # Recurring expense rules and generation
│   ├── settings/      # User settings, language, theme
│   ├── splash/        # Launch routing
│   └── sync/          # Local <-> Firestore sync
├── l10n/              # ARB files and generated localizations (en, hi, mr)
├── firebase_options.dart
└── main.dart          # App entry point
```

Each feature follows Clean Architecture: `data/` (models, datasources, repository implementations), `domain/` (entities, repository contracts, use cases) and `presentation/` (blocs/cubits, screens, widgets).

## Key Components

### Encrypted Local Storage
Every Hive box is opened with AES-256 encryption at startup by `SecureHive` (`lib/core/storage/`). The key is generated once and stored in the platform keystore. Existing plaintext data from older versions is migrated automatically on first launch.

### AI Assistant
The chat assistant runs a small LLM fully on-device (Qwen2.5-0.5B-Instruct by default, via the `flutter_gemma` MediaPipe runtime; any supported `.task` model, such as Gemma, can be configured). Expenses, budgets and summaries are turned into text chunks, embedded with MiniLM (TensorFlow Lite) and retrieved with hybrid search (vector + keyword, fused with Reciprocal Rank Fusion) to ground answers in your own data. On phones with less than 3 GB RAM, or if the model can't start, a "lite mode" answers from the retrieved facts without the LLM. A rule-based safety policy declines investment, tax, loan and medical advice. See [`docs/AI_ARCHITECTURE.md`](docs/AI_ARCHITECTURE.md).

### Recurring Expenses
Recurring rules are stored locally. On each launch, any occurrences that fell due are created as normal expenses (with deterministic ids so re-runs never duplicate) and then synced.

### Sync Engine
Local changes are marked pending and pushed to Cloud Firestore; a failed item is marked `failed` and retried on the next push without aborting the batch. Remote changes are pulled and merged by comparing `updatedAt` timestamps against each record's `syncStatus`: remote edits only overwrite clean (synced) local copies, and when both sides changed the local edit is kept and marked `conflict`, then pushed on the next sync (last writer wins).

### Notifications
Local notifications handle budget alerts and scheduled summaries; Firebase Cloud Messaging delivers server-sent pushes.

## Testing

```bash
flutter test
```

Unit tests cover domain logic (validation, recurrence date math, recurring generation, budget alerts, AI safety and similarity), the app lock cubit, model serialization and the encrypted-storage migration.

## Roadmap

See [`docs/FEATURE_ROADMAP.md`](docs/FEATURE_ROADMAP.md).

## Contributing

Contributions are welcome! Here's how you can help:

1. Fork the repository
2. Create your feature branch (`git checkout -b feat/new-feature`)
3. Commit your changes (`git commit -m "feat: add new feature"`)
4. Push to the branch (`git push origin feat/new-feature`)
5. Open a pull request

Please make sure tests pass: `flutter test`

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgements

- [Flutter](https://flutter.dev/) - Build great layouts
- [Neumorphic Toolkit](https://pub.dev/packages/neumorphic) - Inspired the custom UI
- [FL Chart](https://pub.dev/packages/fl_chart) - For the charts
- [flutter_gemma](https://pub.dev/packages/flutter_gemma) - On-device LLM runtime
- [Qwen2.5](https://huggingface.co/litert-community/Qwen2.5-0.5B-Instruct) - Default on-device chat model
- [all-MiniLM-L6-v2](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) - Sentence embeddings
- [Firebase](https://firebase.google.com/) - Backend services