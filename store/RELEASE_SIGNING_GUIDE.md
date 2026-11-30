# Android Release Signing & CI Publish Guide (`com.yash.kaijubento`)

Follow this one-time setup before triggering the production release workflow (`.github/workflows/release-build.yml`).

> **Security Note:** Never store `.keystore` or `.jks` files inside the git repository. `.gitignore` blocks `*.keystore`, `*.jks`, and `android/build/`.

---

## 1. Generate Your Release Upload Keystore (Outside the Repo)

```bash
mkdir -p ~/kaiju-bento-keys
keytool -genkey -v \
  -keystore ~/kaiju-bento-keys/kaiju-bento-release.keystore \
  -alias kaijubento \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

- Use the **same alphanumeric password** for both the keystore password and the key password (Godot's `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` env var supplies both).
- Back up `~/kaiju-bento-keys/kaiju-bento-release.keystore` securely — Google Play requires the same upload key for all future app updates.

## 2. Base64-Encode the Keystore

```bash
base64 -w 0 ~/kaiju-bento-keys/kaiju-bento-release.keystore
```

Copy the single-line Base64 output to your clipboard.

## 3. Add GitHub Repository Secrets

Open your GitHub repository → **Settings → Secrets and variables → Actions → New repository secret** and create these 3 secrets:

1. `ANDROID_RELEASE_KEYSTORE_BASE64` — single-line Base64 string from Step 2.
2. `ANDROID_RELEASE_KEY_ALIAS` — e.g. `kaijubento`.
3. `ANDROID_RELEASE_KEY_PASSWORD` — alphanumeric keystore/key password from Step 1.

## 4. Trigger the Production Release Pipeline

Push a version tag (e.g. `v1.0.0`):

```bash
git push origin HEAD
git push origin v1.0.0
```

Or open **Actions → Production Release Build (Signed APK + AAB + Web) → Run workflow** (`workflow_dispatch`).

The workflow runs all headless tests, deploys the production Web build to GitHub Pages, and attaches:
- `builds/release/kaiju-bento-v1.0.0-release.apk` (direct Android install)
- `builds/release/kaiju-bento-v1.0.0.aab` (Google Play Console upload)
- `builds/release/kaiju-bento-v1.0.0-web-itch.zip` (itch.io HTML5 upload)
