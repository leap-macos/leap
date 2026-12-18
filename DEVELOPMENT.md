# Blink development

Notes for maintaining Blink. The user-facing documentation is `README.md`.

## Repositories

| Repository | Contents |
|---|---|
| `blink-macos/blink` | Source code, scripts, CI, and the DMGs attached to its releases |
| `blink-macos/homebrew-tap` | `Casks/blink.rb`, so that `brew install --cask blink-macos/tap/blink` works |

Both are public and Blink is MIT licensed (`LICENSE`).

## Requirements

- Apple Silicon Mac with macOS 26.6 or later
- Xcode 26 or later: `actool` compiles the Icon Composer icon. The scripts use Xcode
  through `DEVELOPER_DIR` and do not change `xcode-select`.

## Build

```sh
./scripts/build-app.sh              # build/Blink.app
./scripts/make-dmg.sh               # build/Blink-<version>.dmg (builds the app first)
./scripts/make-cask.sh blink-macos   # build/blink.rb for the tap
swift scripts/make-icon.swift assets   # regenerate the icon artwork
open build/Blink.app
```

The version lives in `Sources/Version.swift`. The app targets arm64 and macOS 26;
`LSMinimumSystemVersion` is 26.6 because earlier 26.x releases can leave a blank Space
after an instant switch.

## Code layout

| Path | Contents |
|---|---|
| `Sources/SystemSpaces.swift` | Space list, active Space, window lookup, macOS shortcut toggle |
| `Sources/DockGesture.swift` | Synthetic Dock swipe, including the macOS 27 HID payload |
| `Sources/SpaceNavigator.swift` | Switch logic and the empty-Space activation guard |
| `Sources/Engine.swift` | Keyboard shortcut and trackpad swipe interception |
| `Sources/AppDelegate.swift` | App lifecycle, menu bar, windows, relaunch after permission |
| `Sources/Views.swift`, `AppState.swift`, `Preferences.swift` | Settings and onboarding UI, live state, stored settings |
| `assets/AppIcon.icon` | Icon Composer document with light, dark and tinted appearances |
| `scripts/` | Build, DMG and cask scripts, Info.plist and cask templates |

Blink only turns off the macOS ⌃ ← / → shortcuts in the running session, and only
while it is active with ⌃ selected. Pausing, choosing other modifiers, quitting or a
termination signal restores them.

## Signing

`build-app.sh` signs with `BLINK_SIGN_IDENTITY` when set, otherwise with the first
"Apple Development" identity in the keychain, otherwise ad hoc. Accessibility
permission is tied to the signature: with a stable identity it survives rebuilds; with
ad hoc signing it must be granted again after every build.

### Setting up the development certificate on a Mac

A free Apple ID is enough; the paid program is only needed for notarization.

1. **Add the Apple ID**: Xcode → Settings → Accounts → "+" → Apple ID.
2. **Create the certificate**: select the account → **Manage Certificates…** → "+" →
   **Apple Development**.
3. **Check that it is valid**:

   ```sh
   security find-identity -v -p codesigning
   ```

   It should list `"Apple Development: <your Apple ID> (<team>)"` and
   `1 valid identities found`.
4. **If it shows `0 valid identities found`**, the keychain is usually missing Apple's
   current intermediate certificate (WWDR G3); an expired older one does not count.
   Compare the issuer of your certificate with the intermediates you have:

   ```sh
   security find-certificate -c "Apple Development" -p | openssl x509 -noout -issuer
   security find-certificate -a -c "Apple Worldwide Developer Relations" -p \
       | openssl x509 -noout -subject -enddate
   ```

   If the issuer says `OU=G3` and no valid G3 intermediate is installed, download
   `AppleWWDRCAG3.cer` from <https://www.apple.com/certificateauthority/> and import it:

   ```sh
   security import AppleWWDRCAG3.cer -k ~/Library/Keychains/login.keychain-db
   ```

   Then run step 3 again.
5. **Rebuild** with `./scripts/build-app.sh`; the output should say
   `signed with: Apple Development: …`. Remove the old Blink entry from
   **Privacy & Security → Accessibility** and grant the permission once more.

## CI

Both workflows run on the `macos-26` runner (Apple Silicon) with Xcode 26.6.

- **`.github/workflows/ci.yml`** runs on pushes to `main` and on pull requests:
  shellcheck, app and DMG build, a signature and CLI smoke test, and `brew style` on
  the generated cask. It builds ad hoc because it has no certificate.
- **`.github/workflows/release.yml`** runs when a `v*` tag is pushed. It checks that
  the tag matches `blinkVersion`, builds and signs the DMG, creates the `v<version>`
  release in this repository with the DMG, and commits `Casks/blink.rb` to the tap.

### Secrets

Set them in `blink-macos/blink`: Settings → Secrets and variables → Actions. Secrets
stay hidden in a public repository and are not passed to workflows triggered by pull
requests from forks.

| Secret | Required | Value |
|---|---|---|
| `TAP_DEPLOY_KEY` | yes | Private half of the SSH deploy key that can write to `blink-macos/homebrew-tap` |
| `SIGNING_CERTIFICATE_P12` | no | Base64 of the signing certificate exported as `.p12` |
| `SIGNING_CERTIFICATE_PASSWORD` | with the above | Password chosen when exporting the `.p12` |

The tap is updated over SSH with a deploy key: it never expires and can only write to
the tap. Deploy keys must be allowed in the organization settings (Member privileges →
Deploy keys). To replace the key:

```sh
ssh-keygen -t ed25519 -N "" -C "blink-macos/blink release workflow" -f tap_deploy_key
gh repo deploy-key add tap_deploy_key.pub --allow-write \
    --title "blink release workflow" -R blink-macos/homebrew-tap
gh secret set TAP_DEPLOY_KEY -R blink-macos/blink < tap_deploy_key
rm tap_deploy_key tap_deploy_key.pub
```

Then delete the old key with `gh repo deploy-key list` and `gh repo deploy-key delete`.

Without the signing secrets the release is signed ad hoc, and every update makes users
grant Accessibility again. With the Apple Development certificate the permission
survives updates, but Apple intends that certificate for development, not distribution.
A Developer ID certificate is the proper one once you join the paid program.

To export the certificate: open Keychain Access → **login** → **My Certificates**,
right-click "Apple Development: …" → **Export…** → `.p12` with a password, then:

```sh
base64 -i Certificates.p12 | pbcopy
```

Paste the clipboard into `SIGNING_CERTIFICATE_P12` and delete the `.p12` file.

### Cost

Standard GitHub-hosted runners, `macos-26` included, are free in public repositories.
Larger runners (`-large`, `-xlarge`) are billed even there, so the workflows avoid them.
Source: [GitHub Actions runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing).

## Releasing

1. Bump `blinkVersion` in `Sources/Version.swift` and commit.
2. Tag and push:

   ```sh
   git tag v<version>
   git push origin main v<version>
   ```

3. Watch the Release workflow, then check: `brew update && brew upgrade --cask blink`.

### Manual release

If CI is unavailable:

```sh
./scripts/make-dmg.sh
./scripts/make-cask.sh blink-macos
gh release create v<version> build/Blink-<version>.dmg \
    --repo blink-macos/blink --title "Blink <version>" --generate-notes
```

Then copy `build/blink.rb` to `Casks/blink.rb` in the tap repository, commit and push.

## Notarization (later)

With a paid Apple Developer Program membership:

1. Create a **Developer ID Application** certificate in Xcode → Settings → Accounts.
2. Build with `BLINK_SIGN_IDENTITY="Developer ID Application: …"` and add
   `--options runtime --timestamp` to `codesign`, which the notary service requires.
3. Submit and staple:

   ```sh
   xcrun notarytool submit build/Blink-<version>.dmg --keychain-profile <profile> --wait
   xcrun stapler staple build/Blink-<version>.dmg
   ```

4. Use the Developer ID `.p12` in `SIGNING_CERTIFICATE_P12` and add the notarization
   steps to `release.yml`.

After that, the First launch steps in `README.md` are no longer needed. Users who
granted Accessibility to an earlier build will be asked once more, because the signing
identity changes.
