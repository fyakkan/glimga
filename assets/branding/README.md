# Branding

- `icon.png` – the Glimga logo (1024x1024, RGB, no alpha, white background). Source for the
  legacy Android icon and all iOS icons.
- `icon_foreground.png` – the logo with the white background made transparent, scaled into the
  Android adaptive-icon safe zone (logo radius 296 px of 1024, safe circle 313 px).
- `splash.png` – transparent logo for the launch screen (shown as 256 dp, logo ~200 dp).
- `splash_android12.png` – 1152 px canvas, logo inside the 768 px circle Android 12+ shows.

The three derived files are made from `icon.png` (white connected to the edge -> transparent,
soft edges kept). Regenerate the platform resources from the repo root:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Config: `flutter_launcher_icons.yaml`, `flutter_native_splash.yaml` (cream `#FBF6EE`, also in dark
mode). No monochrome Android 13 icon: the logo needs its colours and does not work as a silhouette.

Note: flutter_launcher_icons 0.14.4 also rewrites
`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` in `ios/Runner.xcodeproj` to
`AppIcon` – set it back to `YES` after running it.
