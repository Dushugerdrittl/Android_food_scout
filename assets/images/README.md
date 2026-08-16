# Brand Assets

| File | Purpose |
|---|---|
| `app_icon.png` | App/brand icon. Also the source image for the launcher icon — replace it with your **1024×1024** export from Figma, then run `dart run flutter_launcher_icons` to regenerate Android/iOS launcher icons. |
| `product_placeholder.png` | Placeholder shown in product cards/detail when no image URL is available (512×512) |

Referenced in `pubspec.yaml` under `assets/images/`.

> These are simple generated placeholders — replace them with real brand/product
> artwork before release. Regenerate the originals any time with the brand colours
> from `lib/theme/app_colors.dart` (`seed = 0xFF2E7D32`).
