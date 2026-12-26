# Third-party code in `addons/`

Never edited. The hash is the SHA-256 of the sorted list of the SHA-256 and path of each file in the folder, as `ci/addons_hash.sh <folder>` prints it ([workflow](../docs/development/workflow.md#pinned-versions)). TC-CHK-18 calculates it again.

| Folder | Name | Version | Source | Licence | Hash |
| --- | --- | --- | --- | --- | --- |
| `addons/gut/` | GUT | 9.7.1 | https://github.com/bitwes/Gut/releases/tag/v9.7.1 (archive SHA-256 `14969aa46adc84aa08cdd21b9f6d1a64addd92ae60b36f02d0521ed305aa4086`) | MIT | `d2c73004a788353d6fde06c1be0697fc9e44d21deb39b466304e409deeda943e` |
| `addons/admob/` | Poing Studios AdMob plugin, with its Android template for 4.7.2 unpacked in `android/bin/` | 5.1.0 | https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0: `poing-godot-admob-v5.1.0.zip` (SHA-256 `8c53ff52719edf6a81cc7d32a9cdaad2d9e11693c85faca25008a1c19355726f`, its folder `addons/admob/`) and `android-template-v4.7.2.zip` (SHA-256 `f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee`) | MIT | `6729e47510d2ca29a25d694e7ec0242fcb2ec077373680fb3defd54e2e15b5b1` |

Our only addition to a third-party folder: `addons/admob/ios/bin/package.gd`, the single line `const VERSION := "5.1.0"`, so that the plugin finds iOS installed and downloads nothing ([workflow](../docs/development/workflow.md#files-of-the-ad-plugin)). The `android/bin/` and `ios/bin/` folders are excluded by the plugin's own `.gitignore` and were added with `git add --force`.
