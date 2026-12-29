# Expense Tracker

An Android app for tracking income, spending, and money lent to friends. It can also find
transactions in your bank's SMS messages.

Everything stays on the phone. The app doesn't even ask for internet permission.

| Overview | Bank messages | Analysis | Friends |
|---|---|---|---|
| ![Overview](docs/overview.png) | ![Bank messages](docs/messages.png) | ![Analysis](docs/analysis.png) | ![Friends](docs/friends.png) |

## Features

- Total balance, this month's income and spending, and recent transactions
- Add, edit and delete transactions, with undo
- Monthly budget, with a warning when you're close to it or over it
- Reads bank messages (if you allow it) and suggests transactions. Nothing is added until you check it
- Built-in categories, plus your own
- Daily, weekly and monthly charts. Tap a bar to see which categories the money went to
- Money lent and borrowed, with a tick box for what's been repaid
- Back up everything to a file, and restore it
- Search and filter
- Dark mode, following the phone's setting

## Install it

Download `expense-tracker.apk` from the
[latest release](https://github.com/ryuoraiden/expense-tracker/releases/latest) and open it on an
Android phone. Android will ask you to allow installing apps from your browser.

## Run it from the code

You need [Flutter](https://docs.flutter.dev/get-started/install) and an Android phone or emulator.

```
flutter run
```

Run the tests with `flutter test`.

To try the bank messages on an emulator, send it one:

```
adb emu sms send 5551234 "Rs.250 spent on HDFC Bank Card x1234 at AMAZON on 29-12-26"
```

## How it works

1. `Store` holds all the data: transactions, loans, and suggestions waiting to be checked. Screens read
   from it and call its methods to change it.
2. After every change, `Store` saves everything as JSON with `shared_preferences` and tells the screens
   to redraw.
3. `MainActivity.kt` reads the SMS inbox, because Flutter can't do that by itself. `scanMessages` asks it
   for new messages when the app opens, when you come back to it, and when a message arrives.
4. `parseSms` uses regular expressions to find the amount, the direction and the name in a message. It
   skips OTPs, requests, failed payments and reminders.

## Files

| File | What it does |
|---|---|
| `lib/main.dart` | Starts the app and holds the three tabs |
| `lib/models.dart` | `Transaction` and `Loan` |
| `lib/store.dart` | Holds, changes and saves the data |
| `lib/sms.dart` | Finds transactions in messages |
| `lib/stats.dart` | Totals per period and per category, and the budget warning |
| `lib/backup.dart` | Saves a backup file and restores one |
| `lib/money.dart` | Formats amounts and reads typed ones |
| `lib/widgets.dart` | Small pieces that several screens use |
| `lib/screens/` | One file per screen |
| `android/.../MainActivity.kt` | Asks for SMS permission and reads the inbox |
| `test/` | Tests |

## Choices

- **Amounts are whole paise, not decimals.** Decimals like 0.1 can't be stored exactly, so totals would
  slowly go wrong.
- **JSON instead of a database.** One person's transactions fit in memory, and this keeps the code short.
  With tens of thousands of them, SQLite would be the better choice, because every change rewrites
  the whole list.
- **Loans don't change the balance.** They aren't income or spending.

## Limitations

- Banks word their messages differently, so some are missed or misread. That's why you check each one.
- The first scan only goes back to the start of the month.
- If you delete the app, the data goes with it, so make a backup first. The backup file isn't encrypted,
  so keep it somewhere private.
- Android may block SMS access for apps installed from an APK file. If so, open the app's page in the
  phone's settings and choose "Allow restricted settings" from the menu.
