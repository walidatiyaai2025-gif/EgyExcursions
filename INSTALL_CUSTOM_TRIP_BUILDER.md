# Egy Excursions — Custom Trip Builder

App version: **1.1.1+30**  
WordPress plugin: **1.2.0**

## Required order

1. Install and activate the WordPress plugin from `egy-custom-trip-builder-v1.1.0.zip`.
2. Open **Custom Trips** in WordPress and manage the visual tabs; no code editing is required.
3. In Elementor drag the **Egy Trip Builder** widget to the desired page. The shortcode `[egy_custom_trip_builder]` remains available as a fallback.
4. Open the Flutter project and run:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter run
```

For Google Play:

```powershell
flutter build appbundle --release
```

Output: `build\app\outputs\bundle\release\app-release.aab`

## Important

- The WordPress plugin is the source of truth for prices and allowed selections.
- Ticket prices default to zero until entered by an administrator.
- Vehicle and guide prices are per group.
- Meal and ticket prices are per traveler.
- The daily duration is eight hours including the configured transfer allowance.
