# CalcVerse

<p align="center">
  <img src="assets/images/Banner.png" alt="CalcVerse Banner" width="100%" />
</p>

**CalcVerse** is an all-in-one modern calculator and converter app built with Flutter. It brings basic and scientific calculations, trigonometry, geometry, finance calculators, unit converters, and health & age tools into a single clean interface with **Dark**, **Light**, and **System default** themes.

---

## Features

### Mathematics
- **Basic Calculator** — Pill-shaped 5×4 keypad with smart `( )` parentheses, live expression evaluation, comma formatting, gradient result readout, and session history.
- **Scientific Calculator** — Switchable from the **Basic / Scientific** dropdown pill with a 5×5 function block (`π`, `e`, `mod`, `sin`, `cos`, `tan`, `log`, `ln`, `sin⁻¹`, `cos⁻¹`, `tan⁻¹`, `√`, `xʸ`, `x²`, `x³`, `1/x`, `n!`, `|x|`, `eˣ`, `(`, `)`, `%`, `00`), **RAD / DEG** toggles, implicit multiplication, multi-character backspace, and automatic bracket closing for unclosed scientific functions (while keeping plain grouping brackets strict).
- **Calculation History** — View past calculations (latest first) and clear all history with a confirmation dialog.
- **Trigonometry** — Three-tab workspace:
  - **Functions**: Live `sin`, `cos`, `tan`, `sinh`, `cosh`, and `tanh` values with inline **RAD / DEG** toggles.
  - **Triangle**: Right-triangle solver that accepts **any 2** of `Opposite (a)`, `Adjacent (b)`, `Hypotenuse (c)`, or `Angle θ` to compute the other 2, disables the remaining 2 fields automatically, validates inputs, and displays a vector diagram with formulas.
  - **Deg / Rad**: Bidirectional live angle converter.
- **Geometry** — Dropdown selector for **Circle**, **Rectangle**, **Triangle**, **Cube**, **Cylinder**, **Sphere**, and **Cone** with dynamic vector diagrams, formulas, live inputs, and input validation.

### Finance
- **EMI Calculator** — Live loan calculator with **Year / Months** dropdown, Indian rupee formatting (`₹`), Principal vs. Interest **donut chart**, and **Yearly Amortization** schedule (supports `0%` interest).
- **GST Calculator** — **Add GST (+)** and **Remove GST (−)** modes, rate pills (`0%`, `5%`, `12%`, `18%`, `28%`), and live Indian-formatted breakdown of Original Amount, Total GST, CGST, SGST, IGST, and Final Amount.

### Converters
- **Data Converter** — Live **From / To** conversion with swap button across `bit`, `B`, `KB`, `MB`, `GB`, `TB`, and `PB` (1024-based), plus an **All Equivalent Units** table.
- **Temperature Converter** — Live bidirectional **Celsius (`°C`)**, **Fahrenheit (`°F`)**, and **Kelvin (`K`)** cards (supports negative inputs) with formulas.
- **Unit Converter** — 2×3 category grid (**Length**, **Weight**, **Area**, **Volume**, **Speed**, **Time**), live **From / To** selectors with swap button, and a **Quick Equivalents** table.

### Health & Age
- **Age Calculator** — Themed **Date of Birth** and **As of Date** pickers displaying **Exact Age** (`Years`, `Months`, `Days`), **Next Birthday** weekday/date/countdown, and **Time Lived Summary** (`Total Months`, `Total Weeks`, `Total Days`, `Total Hours`).
- **BMI Calculator** — Live calculation with `cm` / `ft` / `inch` and `kg` / `lbs` dropdowns, horizontal 4-segment color scale bar with marker dot, category badge, **Healthy Range**, and legend.

### Settings
- **Theme** — Choose between **System default**, **Dark**, and **Light**.
- **Feedback** — Opens the email app pre-filled to `neelsavsani7@gmail.com`.
- **Rate Us** — Placeholder (`Feature coming soon`).
- **More Apps** — Showcases **SamVibhag** with link to Google Play Store.
- **Privacy and Policy** — Opens external policy link.
- **Share App** — Shares CalcVerse via the native share sheet.

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, ThemeMode state & named routes
├── screens/
│   ├── home_screen.dart          # Basic & Scientific calculator
│   ├── history_screen.dart       # Session calculation history
│   ├── trigo_screen.dart         # Functions, Triangle solver & Deg/Rad converter
│   ├── geo_screen.dart           # 2D & 3D geometry calculator with diagrams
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
│   └── calculator_logic.dart     # Expression parsing & scientific evaluation
├── widgets/
│   ├── app_drawer.dart           # Grouped sidebar navigation
│   └── calc_button.dart          # Reusable pill/gradient keypad button
└── theme/
    └── app_colors.dart
```

---

## Tech Stack

- **Flutter** (Dart SDK `^3.10.7`)
- [`math_expressions`](https://pub.dev/packages/math_expressions) — Expression parsing & evaluation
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
   flutter analyze
   ```
4. **Run tests:**
   ```bash
   flutter test
   ```

---

## Current Notes

- Calculation history is stored in memory for the current session.
- **Rate Us** is currently a placeholder (`Feature coming soon`) until the store listing URL is available.
- **Privacy and Policy** currently links to `https://github.com` and can be updated to a dedicated policy URL.

---

## Author

Developed by **Neel Savsani** — `neelsavsani7@gmail.com`
