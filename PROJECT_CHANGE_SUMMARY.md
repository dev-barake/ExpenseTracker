# Project Change Summary

This document summarizes the Expense Tracker updates implemented during the
recent development work.

## Dashboard and Money Plan

- Added monthly M-Pesa income to the income figures used by the home screen and
  Money Plan, including relevant available-balance and report calculations.
- Clarified the home summary cards with explicit expense and income labels,
  icons, and consistent sizing.
- Refreshes Money Plan data after returning from the M-Pesa transaction screen.

## Expense Categories and Charts

- Updated the built-in categories to a more general household budget set:
  Housing & rent, Groceries, Transportation, Utilities, Healthcare, Education,
  Dining & takeout, Shopping, Bills & subscriptions, Personal care, and Other
  expenses.
- Added a reusable category chart color palette with further generated colors
  for larger category lists. Colors are defined in
  [`lib/constants/category_colors.dart`](lib/constants/category_colors.dart).
- Updated the category spending chart to include all categories, use a
  continuous ring, and show a selected category's total when its ring section
  or legend entry is selected.
- Added bar and smooth line views to the category expense chart, with Week,
  Month, and Year periods, period navigation, dynamic vertical scaling,
  period totals, and date/value tooltips constrained to the chart.

## Expense Entry and Management

- Redesigned the category-screen Add Expense flow as a dialog while retaining
  the existing home-screen form presentation.
- Improved expense form spacing, category selection styling, category icons,
  and the submit button label.
- Replaced the prior off-screen floating SnackBar notification approach with a
  reusable rounded notification overlay positioned at the top of the screen.
- Added an edit-expense category dropdown populated from saved categories,
  with spacing between the edit fields.
- Added a delete control and swipe-to-delete for expense cards. Both require
  confirmation before deletion.

## M-Pesa Messages

- Added an Android history sync option for a user-selected lookback of 1–60
  months. SMS history is read only after the user initiates sync and grants
  SMS permissions.
- Reuses transaction parsing for live and historical messages, excludes
  balance inquiries, and filters the inbox to messages that indicate money
  was received.
- Stores the matched message text and allocation status, and shows whether an
  imported incoming transaction is pending or already allocated.
- Matches existing income, expense, or savings records by transaction
  reference when importing history to avoid presenting previously recorded
  transactions as new.
- Updated the local database schema to version 6 to store M-Pesa message text.

Historical import is limited to messages that the parser recognizes as M-Pesa
incoming-money confirmations; it does not import every SMS or outgoing M-Pesa
message.

## Validation

- Added focused tests for incoming-message inclusion and sent/balance-message
  exclusion in
  [`test/models/mpesa_inbox_transaction_test.dart`](test/models/mpesa_inbox_transaction_test.dart).
- The four focused tests passed.
- Dart formatting and targeted analysis were run. Analysis reported no errors;
  informational Flutter Material deprecation notices remain.
- Flutter app run/build commands were not used.
