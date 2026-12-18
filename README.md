# EcoCycle — A Circular Economy Marketplace for Sustainable Product Exchange

EcoCycle is a modern, eco-friendly Flutter mobile application developed for a Flutter lab assignment. The application helps users reduce community waste by selling, donating, and reusing items they no longer need. It promotes sustainable living by allowing users to explore second-hand products, discover free donation opportunities, manage favorite items in a wishlist, track listings/exchanges, and celebrate environmental contributions via Eco Points and CO₂ savings metrics.

> **Architecture:** EcoCycle now uses a 4-layer REST architecture (UI → ViewModel → Repository → API Service) plus SharedPreferences local persistence. There is no private EcoCycle server, so the app uses [JSONPlaceholder](https://jsonplaceholder.typicode.com) as a public testing REST API for GET/POST/PUT/DELETE. JSONPlaceholder does **not** provide real authentication or permanent storage. Login credentials are checked locally (demo account + registered accounts), sessions and wishlist IDs are saved on the device, and listings stay available offline from cache.

---

## 1. Design & Brand Identity
- **Primary Color:** Forest Green (`#245C46`)
- **Secondary Color:** Sage Green (`#A8C7A1`)
- **Background Color:** Warm Off-White (`#F7F8F2`)
- **Accent Color:** Soft Yellow (`#F2D675`)
- **Design Elements:** Rounded cards, subtle elevation shadows, consistent typography, custom status badges, responsive mobile layouts, and fallback gradient placeholders.

---

## 2. Modular File Architecture

```text
lib/
├── main.dart                               # Binding + PreferencesService.init + runApp
├── app.dart                                # MaterialApp, theme, session-based initial route
├── models/
│   ├── product.dart                        # Product JSON toJson/fromJson + API post mapping
│   ├── user_model.dart                     # User profile JSON model
│   └── exchange_request.dart               # Exchange request JSON model
├── data/
│   └── sample_products.dart                # Offline seed listings
├── services/
│   ├── api_service.dart                    # Layer 4 HTTP GET/POST/PUT/DELETE + ApiException
│   ├── preferences_service.dart            # SharedPreferences hydration and write-through
│   ├── auth_service.dart                   # Compatibility facade over AuthViewModel
│   └── product_service.dart                # Compatibility facade over ProductViewModel
├── repositories/
│   ├── auth_repository.dart                # Layer 3 auth + session persistence
│   └── product_repository.dart             # Layer 3 listings, cache, wishlist, CRUD
├── viewmodels/
│   ├── view_state.dart                     # initial / loading / success / error
│   ├── auth_viewmodel.dart                 # Layer 2 ChangeNotifier for auth
│   └── product_viewmodel.dart              # Layer 2 ChangeNotifier for catalog
├── navigation/
│   └── app_routes.dart                     # Named routes
├── screens/ ...                            # Existing Lab 1/2 UI (unchanged design)
├── widgets/ ...
└── utils/
```

### REST endpoints used (JSONPlaceholder)

| Action | Method | Endpoint |
|---|---|---|
| Fetch community listings | GET | `/posts?_limit=8` |
| Create listing / login payload / exchange | POST | `/posts` |
| Update listing or profile bio | PUT | `/posts/{id}` |
| Delete listing | DELETE | `/posts/{id}` |

Demo login: `arfa@ecocycle.org` / `password123`. New accounts are stored on the device so you can log in again after restart. JSONPlaceholder will fake POST/PUT/DELETE success but will not keep those records on the server.

---

## 3. Screen Navigation Flow

The application uses Flutter's centralized named routing system in [app_routes.dart](file:///c:/flutter_projects/ecocycle_app/lib/navigation/app_routes.dart):

1. **`/login` (Login Screen)**
   - Pre-fills demo credentials (`arfa@ecocycle.org` / `password123`) or accepts any valid email/password.
   - Allows "Continue as Guest".
   - Links to **`/registration`**.
   - On login success, replaces navigation stack with **`/home`**.

2. **`/registration` (Registration Screen)**
   - Validates name, email, and matching passwords.
   - On registration success, saves the account and session locally and routes to **`/home`**.

3. **`/home` (Home Screen with 5 Tabs)**
   - Uses an `IndexedStack` to preserve state across tab switches without rebuilding.
   - **Tab 1: Home** — Personalized greeting, sustainability banner, category chips, featured items, recently added grid, and "List an Item" shortcut.
   - **Tab 2: Explore** — Live keyword search, horizontally scrollable category chips, and filter chips for `All`, `For Sale`, and `Free Donations`.
   - **Tab 3: Wishlist** — Displays saved items, allows instantaneous removal via heart icon, and shows an empty state illustration when empty.
   - **Tab 4: My Items** — Segmented control between `My Listings` and `My Exchanges`. Users can change item status (`Available`, `Requested`, `Sold`, `Donated`), edit listings, or delete listings.
   - **Tab 5: Profile** — Displays avatar, Eco Points, CO₂ savings, statistics, community rules, and a Logout button with a confirmation dialog.

4. **`/product-details` (Product Details Screen)**
   - Displays full image, item condition, location, seller rating, and circular description.
   - Includes a Wishlist toggle and a "Request Item" button which triggers a local exchange request dialog and adds the item to `My Exchanges`.

5. **`/add-edit-product` (Add/Edit Product Screen)**
   - Form for creating new items or editing existing listings.
   - Toggling between `Sell` and `Donate` automatically updates price inputs and tags.
   - Includes preset curated photos for immediate visual preview.

6. **Logout Flow**
   - Profile tab or App Bar presents a Logout option.
   - Displays a confirmation dialog: "Are you sure you want to log out?".
   - Upon confirmation, `AuthService.logout()` clears the active session and navigates back to `/login`.

---

## 4. How to Run the Application

### Prerequisites
- Flutter SDK (3.13+ or higher)
- Android Studio / VS Code / Antigravity IDE
- Connected Android/iOS device, emulator, or Chrome/Desktop support

### Steps:
```bash
# 1. Fetch dependencies
flutter pub get

# 2. Verify static analysis (0 errors/warnings)
flutter analyze

# 3. Run all tests
flutter test

# 4. Launch on connected device or emulator
flutter run

# Or run on Chrome / Web:
flutter run -d chrome
```

---

## 5. Required Submission Screenshots

All 10 required screenshots have been captured and are stored in the [`screenshots/`](file:///c:/flutter_projects/ecocycle_app/screenshots) folder:

| # | Screen Name | File Path |
|---|-------------|-----------|
| 1 | **Login Screen** | [`screenshots/1_login_screen.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/1_login_screen.png) |
| 2 | **Registration Screen** | [`screenshots/2_registration_screen.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/2_registration_screen.png) |
| 3 | **Home Tab Dashboard** | [`screenshots/3_home_tab.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/3_home_tab.png) |
| 4 | **Explore Tab with Filters** | [`screenshots/4_explore_tab.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/4_explore_tab.png) |
| 5 | **Product Details Screen** | [`screenshots/5_product_details_screen.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/5_product_details_screen.png) |
| 6 | **Wishlist Tab** | [`screenshots/6_wishlist_tab.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/6_wishlist_tab.png) |
| 7 | **My Items & Exchanges Tab** | [`screenshots/7_my_items_tab.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/7_my_items_tab.png) |
| 8 | **Add/Edit Product Screen** | [`screenshots/8_add_edit_product_screen.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/8_add_edit_product_screen.png) |
| 9 | **Profile Tab with Eco Points** | [`screenshots/9_profile_tab.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/9_profile_tab.png) |
| 10 | **Logout Confirmation Dialog** | [`screenshots/10_logout_confirmation_dialog.png`](file:///c:/flutter_projects/ecocycle_app/screenshots/10_logout_confirmation_dialog.png) |

To re-generate or refresh the screenshots automatically at any time, simply execute:
```bash
flutter test test/generate_screenshots_test.dart
```
