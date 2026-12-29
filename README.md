# CalcVerse

<p align="center">
  <img src="assets/images/Banner.png" alt="CalcVerse Banner" width="100%" />
</p>

**CalcVerse** is an all-in-one modern calculator and converter app built with Flutter. It brings basic and scientific calculations, trigonometry, geometry, equation solving, matrix operations, finance calculators, unit converters, and health & age tools into a single clean interface with **Dark**, **Light**, and **System default** themes, **persistent calculation history**, and **connectivity-aware banner ads**.

---

## Features

### Unified Experience
- **Consistent Header**: Every calculator and converter screen features a **Menu** button on the left and a **History** button on the right (theme switching lives inside **Settings**).
- **Explicit `Calculate` Action**: Every calculator and converter displays results and saves to history when you tap **Calculate**, **Calculate Roots**, or **`=`**.
- **Persistent History**: All saved calculations across every mode persist locally via `shared_preferences` until deleted individually, cleared via **Clear All** (with `Yes` / `No` confirmation), or app data is cleared.
  - Tapping **Open** on any history card navigates directly to that calculator and restores its exact inputs, settings, and calculated result.
- **Smart Bottom Banner Ad**: All screens **except** the Basic and Scientific calculator screen include a bottom banner ad with a shimmer placeholder that checks network connectivity first — collapsing immediately when offline, and waiting up to **8 seconds** on slow networks before collapsing.

### Mathematics
- **Basic Calculator** — Pill-shaped 5×4 keypad with smart `( )` parentheses, live expression preview, comma formatting, gradient result readout, and history saving on `=`.
- **Scientific Calculator** — Switchable from the **Basic / Scientific** dropdown pill with a 5×5 function block (`π`, `e`, `mod`, `sin`, `cos`, `tan`, `log`, `ln`, `sin⁻¹`, `cos⁻¹`, `tan⁻¹`, `√`, `xʸ`, `x²`, `x³`, `1/x`, `n!`, `|x|`, `eˣ`, `(`, `)`, `%`, `00`), **RAD / DEG** toggles, implicit multiplication, multi-character backspace, and automatic bracket closing for unclosed scientific functions (while keeping plain grouping brackets strict).
- **Trigonometry** — Three-tab workspace:
  - **Functions**: `sin`, `cos`, `tan`, `sinh`, `cosh`, and `tanh` values computed on `=` with inline **RAD / DEG** toggles.
  - **Triangle**: Right-triangle solver that accepts **any 2** of `Opposite (a)`, `Adjacent (b)`, `Hypotenuse (c)`, or `Angle θ` to solve the other 2, disables the remaining 2 fields automatically, validates inputs, and displays a vector diagram with formulas.
  - **Deg ↔ Rad**: Bidirectional angle converter calculated on button tap.
- **Geometry** — Dropdown selector for **Circle**, **Rectangle**, **Triangle**, **Cube**, **Cylinder**, **Sphere**, and **Cone** with dynamic vector diagrams, formulas, validation, and explicit **Calculate** button.
- **Equation Solver** — Two-tab solver:
  - **Linear**: Supports `2`, `3`, or **Custom number (`n`)** up to **8 equations** using Gaussian elimination with partial pivoting (`Unique Solution`, `Infinite Solutions`, `No Solution`). Equation rows wrap cleanly onto the next line for `n ≥ 4`. Entering `n > 8` highlights the field in red, disables the equation inputs and **Calculate Roots**, and shows a toast (`Up to 8 equations are allowed.`).
  - **Polynomial**: Supports `Degree 2: Quadratic (x²)`, `Degree 3: Cubic (x³)`, and **Custom degree (`n`)** up to **degree 8** (exact discriminant for quadratic, Durand-Kerner complex root finder for degrees 3–8) with live equation preview, 2-column coefficient inputs, root count badge, and per-root `Real` / `Complex` badges. Entering degree `> 8` highlights the field in red, disables inputs, and shows a toast (`Up to degree 8 is allowed.`).
- **Matrix Calculator** — Bracketed input and result cards supporting matrix sizes `1×1` through `5×5` with live compatibility checks:
  - **Addition (`A + B`)**
  - **Subtraction (`A − B`)**
  - **Matrix Multiplication (`A × B`)**
  - **Transpose (`Aᵀ`)**
  - **Adjoint (`adj(A)`)**
  - **Inverse (`A⁻¹`)** (displays `det(A)` non-singular / singular check)
  - **Determinant (`det(A)`)**

### Finance
- **EMI Calculator** — Loan calculator with **Year / Months** dropdown, Indian rupee formatting (`₹`), Principal vs. Interest **donut chart**, and **Yearly Amortization** schedule (supports `0%` interest).
- **GST Calculator** — **Add GST (+)** and **Remove GST (−)** modes, rate pills (`0%`, `5%`, `12%`, `18%`, `28%`), and Indian-formatted breakdown of Original Amount, Total GST, CGST, SGST, IGST, and Final Amount.

### Converters
- **Data Converter** — **From / To** conversion with swap button across `bit`, `B`, `KB`, `MB`, `GB`, `TB`, and `PB` (1024-based), plus an **All Equivalent Units** table.
- **Temperature Converter** — Bidirectional **Celsius (`°C`)**, **Fahrenheit (`°F`)**, and **Kelvin (`K`)** cards (supports negative inputs) with formulas; converts from the last-edited field on **Calculate**.
- **Unit Converter** — 2×3 category grid (**Length**, **Weight**, **Area**, **Volume**, **Speed**, **Time**), **From / To** selectors with swap button, and a **Quick Equivalents** table.

### Health & Age
- **Age Calculator** — Themed **Date of Birth** and **As of Date** pickers displaying **Exact Age** (`Years`, `Months`, `Days`), **Next Birthday** weekday/date/countdown, and **Time Lived Summary** (`Total Months`, `Total Weeks`, `Total Days`, `Total Hours`).
- **BMI Calculator** — Supports `cm` / `ft` / `inch` and `kg` / `lbs` dropdowns, horizontal 4-segment color scale bar with marker dot, category badge, **Healthy Range**, and legend.

### History
- **Persistent History Screen** — Lists all saved calculations across all 13 calculator modes (latest first) with mode badges, relative timestamps, **Open** (restores full state in the original calculator), **Delete**, and **Clear All** (`Yes` / `No` confirmation dialog).

### Settings
- **Theme** — Choose between **System default**, **Dark**, and **Light**.
- **Feedback** — Opens the email app pre-filled to `neelsavsani7@gmail.com` with subject `FeedBack regarding CalcVerse`.
- **Rate Us** — Placeholder (`Feature coming soon`).
- **More Apps** — Showcases **SamVibhag** with link to Google Play Store.
- **Privacy and Policy** — Opens external policy link.
- **Share App** — Shares CalcVerse via the native share sheet.

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, MobileAds/HistoryStore init, ThemeMode & routes
├── screens/
│   ├── home_screen.dart          # Basic & Scientific calculator (ad-free)
│   ├── history_screen.dart       # Persistent calculation history with Open / Delete / Clear All
│   ├── trigo_screen.dart         # Functions, Triangle solver & Deg/Rad converter
│   ├── geo_screen.dart           # 2D & 3D geometry calculator with diagrams
│   ├── equation_screen.dart      # Linear (2–8 vars) & Polynomial (degree 2–8) solver
│   ├── matrix_screen.dart        # Matrix operations with bracketed UI & validation
│   ├── emi_screen.dart           # EMI calculator, donut chart & amortization table
│   ├── gst_screen.dart           # Add/Remove GST calculator
│   ├── data_screen.dart          # Digital storage converter
│   ├── temperature_screen.dart   # Bidirectional C / F / K converter
│   ├── uni_screen.dart           # Multi-category unit converter
│   ├── age_screen.dart           # Exact age & birthday countdown calculator
│   ├── bmi_screen.dart           # BMI calculator with horizontal scale bar
│   ├── settings_screen.dart      # App settings & links
│   ├── theme_screen.dart         # System / Dark / Light theme picker
│   └── more_apps_screen.dart     # SamVibhag showcase
├── utils/
│   ├── calculator_logic.dart     # Expression parsing & scientific evaluation
│   ├── equation_solver.dart      # Gaussian elimination & Durand-Kerner polynomial solver
│   ├── matrix_math.dart          # Matrix arithmetic, det, adj & inverse
│   ├── history_item.dart         # HistoryMode enum & HistoryItem JSON model
│   └── history_store.dart        # ChangeNotifier singleton backed by shared_preferences
├── widgets/
│   ├── app_drawer.dart           # Grouped sidebar navigation
│   ├── bottom_banner_ad.dart     # Connectivity-aware AdMob banner with shimmer & 8s collapse
│   ├── calc_button.dart          # Reusable pill/gradient keypad button
│   └── calculate_button.dart     # Shared full-width gradient Calculate button
└── theme/
    └── app_colors.dart
```

---

## Tech Stack

- **Flutter** (Dart SDK `^3.10.7`)
- **Android Package Name**: `com.neelsavsani.calcverse`
- [`math_expressions`](https://pub.dev/packages/math_expressions) — Expression parsing & evaluation
- [`shared_preferences`](https://pub.dev/packages/shared_preferences) — Persistent local history storage
- [`google_mobile_ads`](https://pub.dev/packages/google_mobile_ads) — Bottom banner ads
- [`connectivity_plus`](https://pub.dev/packages/connectivity_plus) — Network connectivity detection
- [`shimmer`](https://pub.dev/packages/shimmer) — Banner loading shimmer placeholder
- [`url_launcher`](https://pub.dev/packages/url_launcher) — External links & feedback emails
- [`share_plus`](https://pub.dev/packages/share_plus) — Native share sheet
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) — App launcher icon generation
- [`flutter_lints`](https://pub.dev/packages/flutter_lints) — Recommended lint rules

---

## Getting Started

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run the app:**
   ```bash
   flutter run
   ```
3. **Run static analysis:**
   ```bash
   flutter analyze lib/main.dart lib/utils lib/widgets lib/screens test/widget_test.dart
   ```
4. **Run tests:**
   ```bash
   flutter test
   ```
   *(All 24 unit and widget tests pass.)*

---

## Pre-Release Notes

- **AdMob IDs**: Replace Google's sample **App ID** in `android/app/src/main/AndroidManifest.xml` (`com.google.android.gms.ads.APPLICATION_ID`) and the test **Banner Ad Unit IDs** in `lib/widgets/bottom_banner_ad.dart` (`defaultAdUnitId`) before publishing to Google Play.
- **Rate Us**: Currently a placeholder (`Feature coming soon`) until the store listing URL is available.
- **Privacy and Policy**: Currently links to `https://github.com` and can be updated to a dedicated policy URL.

---

## Author

Developed by **Neel Savsani** — `neelsavsani7@gmail.com`
