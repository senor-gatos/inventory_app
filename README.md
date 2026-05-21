# Inventory App

A personal Flutter inventory tracker. Scan barcodes or enter products manually, track stock levels, and get alerted when items run low or are approaching expiry.

## Features

### Inventory
- **Barcode scanning** — scan a product and auto-fill name + category via a four-API fallback chain (Open Food Facts → Open Beauty Facts → Open Products Facts → UPC Item DB)
- **Manual entry** — add any product by hand with full field control
- **Per-product thresholds** — set individual low-stock limits per item
- **Low-stock alerts** — in-app highlight (orange/red card), push notification, and Shopping List screen
- **+/− quantity buttons** — adjust stock inline without opening an edit screen
- **Swipe to delete** — swipe a card left to delete with confirmation
- **Sort & Group** — sort by low-stock first / name / quantity; optionally group by category
- **Dark mode** — toggle in Settings, persisted across restarts
- **Expiration dates** — optional per-product expiry date set via date picker
- **Date tracking** — Date added (automatic) and Last purchased (stamped when Bought is tapped) shown in the edit form

### Expiry Alerts
- **Card badge** — expiry badge on every card that has a date: red (expired/today), orange (within alert window), grey (further out)
- **Push notification** — fires on app launch for any product expiring within your alert window
- **Configurable window** — Settings → Notifications → Expiry alert: 3 / 7 / **14** / 30 days (default 14)

### Shopping List
- **Auto-populated** — all inventory items below their threshold appear automatically
- **Bought** — tap Bought, enter new quantity; item disappears from the list and Last purchased date is stamped
- **Exclude / Restore** — snooze items you'll buy later; restore them from the collapsible Excluded section
- **Add manually** — add one-off items not in inventory (e.g. "birthday candles")
- **Share** — send the active shopping list as plain text via email, iMessage, WhatsApp, etc.

### Data
- **Export to CSV** — share a spreadsheet to your PC, email, or cloud storage
- **Export raw database** — full `.db` backup for lossless restore
- **Import from CSV** — add products from a spreadsheet with automatic deduplication (by barcode, then by name)
- **Restore from backup** — replace the database from a previously exported `.db` file

## Tech Stack

| Concern | Package |
|---|---|
| Local database | `drift` (type-safe SQLite ORM) |
| State management | `flutter_riverpod` |
| Navigation | `go_router` |
| Barcode scanning | `mobile_scanner` |
| Push notifications | `flutter_local_notifications` |
| Product lookup | Open Food Facts · Open Beauty Facts · Open Products Facts · UPC Item DB (`http`) |
| File sharing | `share_plus` |
| File picking | `file_picker` |
| CSV parsing | `csv` |

## Prerequisites

- Flutter 3.10+ — [install guide](https://docs.flutter.dev/get-started/install)
- **Windows only:** Enable Developer Mode → Settings → System → Developer Mode (required for Flutter's symlink support)

## Getting Started

```bash
# Install dependencies
flutter pub get

# Generate Drift + Riverpod code (run after any model change)
dart run build_runner build --delete-conflicting-outputs

# Run on a connected device or emulator
flutter run
```

## Project Structure

```
lib/
├── main.dart                          # Entry point — seeds categories, checks expiry on launch
├── core/
│   ├── database/
│   │   ├── app_database.dart          # Drift @DriftDatabase, schema v2 migration
│   │   ├── database_provider.dart     # Riverpod keepAlive provider for AppDatabase
│   │   ├── tables/
│   │   │   ├── categories_table.dart  # id, name, colorValue, iconCode, isDefault
│   │   │   └── products_table.dart    # id, name, barcode, categoryId, qty, threshold,
│   │   │                              # unit, expirationDate, purchasedAt, createdAt, updatedAt
│   │   └── daos/
│   │       ├── categories_dao.dart    # CRUD + watch stream for categories
│   │       └── products_dao.dart      # CRUD + watch stream + updateAfterPurchase
│   ├── notifications/
│   │   └── notification_service.dart  # Low-stock (ch: low_stock) + expiry (ch: expiry) alerts
│   ├── router/
│   │   └── app_router.dart            # GoRouter routes + AppShell (bottom nav)
│   ├── services/
│   │   ├── product_lookup_service.dart # 4-API fallback lookup → ProductDraft
│   │   ├── data_transfer_service.dart  # CSV export/import, DB backup/restore
│   │   └── expiry_service.dart         # daysUntil helper + checkAndNotify on launch
│   └── theme/
│       ├── app_theme.dart             # Material 3 color scheme, light + dark
│       └── theme_provider.dart        # ThemeModeNotifier — persisted dark/light toggle
└── features/
    ├── products/
    │   ├── providers/
    │   │   ├── products_provider.dart      # StreamProvider watching all products
    │   │   ├── categories_provider.dart    # StreamProvider watching all categories
    │   │   ├── filter_providers.dart       # Selected category + search query state
    │   │   └── sort_provider.dart          # SortOption, GroupBy, applySort, groupByCategory
    │   ├── screens/
    │   │   ├── product_list_screen.dart    # Main list: search, filter, sort/group, swipe-delete
    │   │   └── add_edit_product_screen.dart # Form with barcode scan + expiry date picker
    │   └── widgets/
    │       ├── product_card.dart           # Low-stock highlight + expiry badge + edit button
    │       ├── category_filter_bar.dart    # Horizontal filter chip row
    │       └── quantity_control.dart       # +/− inline quantity widget
    ├── shopping_list/
    │   ├── providers/
    │   │   └── shopping_list_providers.dart # ExcludedProductsNotifier + ManualShoppingNotifier
    │   └── screens/
    │       └── shopping_list_screen.dart    # Active / Excluded / Manual sections + share
    └── settings/
        ├── screens/
        │   ├── settings_screen.dart          # Appearance, Notifications, Categories, Data
        │   └── manage_categories_screen.dart # Add/edit/delete custom categories
        └── widgets/
            └── category_form_dialog.dart     # Name + color + icon picker dialog
```

## Key Flows

### Adding a product via barcode
1. Tap **+** → AddEditProductScreen opens in add mode
2. Tap the scan button → camera opens (`mobile_scanner`)
3. Barcode detected → `ProductLookupService.lookup(barcode)` tries four APIs in order:
   - **Open Food Facts** — food, drinks, groceries
   - **Open Beauty Facts** — cosmetics, personal care, shampoo
   - **Open Products Facts** — cleaning & household goods
   - **UPC Item DB** (trial, 100 req/day) — electronics, office, everything else
4. First API to return a result wins; name + category pre-filled
5. If all four miss → "not found" snackbar, manual entry
5. Set quantity, threshold, unit, optional expiry date → **Add product**

### Low-stock alert
- Every time a `−` tap reduces a product's quantity to ≤ its threshold:
  - Card turns orange/red with a warning icon
  - A push notification fires (`NotificationService.showLowStockAlert`)
  - Product appears on the Shopping List screen

### Expiry alert
- On each app launch, `ExpiryService.checkAndNotify` queries all products with an expiry date
- Products expiring within the configured window (default 14 days) get a push notification
- The card badge updates in real time: red = expired/today, orange = within window, grey = further out

### Shopping list lifecycle
1. Item drops below threshold → appears in **Low Stock** section automatically
2. Tap **Bought** → enter new quantity → item disappears when qty > threshold; `purchasedAt` is stamped
3. Tap **Exclude (💤)** → item moves to collapsible **Excluded** section
4. Tap **Restore** → item returns to the active list
5. Tap **+** in AppBar → add a one-off manual item
6. Manual item done → tap **Done** to remove it
7. Tap **Share** → sends active low-stock + manual items as plain text

### CSV round-trip
- **Export:** products + categories → `inventory_YYYY-MM-DD.csv` → system share sheet
- **Import:** pick a `.csv` file → parse rows → skip by barcode (if present) or by name → insert new rows → show "X added, Y skipped" summary

## Running Tests

```bash
flutter test
```

| Test file | What it covers |
|---|---|
| `test/database/dao_test.dart` | DAO CRUD, streams, barcode/name lookup, expirationDate + purchasedAt persistence |
| `test/services/product_lookup_service_test.dart` | 4-API fallback chain, short-circuit on first hit, UPC Item DB parsing, expanded keyword mapping |
| `test/services/data_transfer_service_test.dart` | CSV build format, import deduplication logic |
| `test/services/expiry_service_test.dart` | daysUntil, ExpiryAlertDaysNotifier, expiry window filtering, updateAfterPurchase |
| `test/providers/low_stock_test.dart` | Low-stock filtering (quantity ≤ threshold) |
| `test/providers/sort_test.dart` | All 5 sort modes + groupByCategory edge cases |
| `test/providers/theme_test.dart` | ThemeModeNotifier toggle + SharedPreferences persistence |
| `test/features/shopping_list/shopping_list_providers_test.dart` | Exclude/restore, manual items, JSON serialization, persistence |

## Regenerating Code After Schema Changes

Any change to a `*_table.dart` or a `@riverpod`-annotated file requires regenerating:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Database Schema

Current version: **2**. Migrations are handled automatically on upgrade.

| Version | Change |
|---|---|
| 1 | Initial schema (categories + products) |
| 2 | Added `expiration_date` and `purchased_at` columns to products |

## Default Categories

Seeded on first launch (guarded by `SharedPreferences` flag `categories_seeded`):

| Name | Use case |
|---|---|
| Food & Drink | Groceries, beverages |
| Cleaning & Household | Detergents, paper products |
| Personal Care | Hygiene, cosmetics |
| Electronics | Cables, batteries |
| Office | Stationery, printer supplies |
| Other | Catch-all |

Custom categories (name + color + icon) can be added/edited/deleted from **Settings → Manage Categories**.
