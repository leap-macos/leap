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
./scripts/dev.sh                    # build and run Blink Dev; Ctrl+C returns to the installed Blink
./scripts/build-app.sh              # build/Blink.app
./scripts/build-app.sh --dev        # build/Blink Dev.app
./scripts/make-dmg.sh               # build/Blink-<version>.dmg (builds the app first)
./scripts/make-cask.sh blink-macos   # build/blink.rb for the tap
./scripts/make-appcast.sh blink-macos   # build/appcast.xml, needs SPARKLE_PRIVATE_KEY
swift scripts/make-icon.swift assets   # regenerate the icon artwork
```

`./scripts/dev.sh` is the day-to-day loop. It builds **Blink Dev**, a separate app
(`io.github.blink-macos.blink.dev`) with its own settings and its own Accessibility
entry, so it never touches the installed Blink. It quits the installed Blink, opens
Blink Dev, streams its log, and on Ctrl+C quits Blink Dev and reopens the installed
Blink. Blink Dev has no updater. Grant it Accessibility once: the Apple Development
signature keeps the grant across rebuilds.

The version lives in `Sources/Version.swift`. The app targets arm64 and macOS 26;
`LSMinimumSystemVersion` is 26.6 because earlier 26.x releases can leave a blank Space
after an instant switch.

`scripts/fetch-sparkle.sh` downloads the pinned Sparkle release into `build/` and checks
its SHA-256; the build embeds the framework without its XPC services, which only
sandboxed apps need. To upgrade Sparkle, change `SPARKLE_VERSION` and `SPARKLE_SHA256`
there.

## Code layout

| Path | Contents |
|---|---|
| `Sources/SystemSpaces.swift` | Space list, active Space, window lookup, macOS shortcut toggle |
| `Sources/DockGesture.swift` | Synthetic Dock swipe, including the macOS 27 HID payload |
| `Sources/SpaceNavigator.swift` | Switch logic and the empty-Space activation guard |
| `Sources/Engine.swift` | Keyboard shortcuts and trackpad swipe interception |
| `Sources/AppSpaceJump.swift` | Instant jump to the Space of an app that was just activated |
| `Sources/AppDelegate.swift` | App lifecycle, menu bar, windows, relaunch after permission |
| `Sources/Views.swift`, `AppState.swift`, `Preferences.swift` | Settings and onboarding UI, live state, stored settings |
| `Sources/Updates.swift` | Sparkle updater: automatic checks and Check for Updates… |
| `assets/AppIcon.icon` | Icon Composer document with light, dark and tinted appearances |
| `scripts/` | Build, DMG and cask scripts, Info.plist and cask templates |

Blink only turns off the macOS ⌃ ← / → and ⌃ 1 … 9 shortcuts (symbolic hot keys 79,
81 and 118–126) in the running session, and only while the matching Blink shortcut is
on with ⌃ selected. It saves each shortcut's state first and restores it on pause,
another modifier choice, quit or a termination signal. `restore-shortcuts` reapplies
the states saved in the macOS keyboard settings.

The app jump reacts to `didActivateApplicationNotification`, which arrives about 25 ms
after the switch, while macOS needs about 290 ms to change Spaces; Blink's jump lands
in about 40 ms.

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
  the generated cask. On `main` it signs with the release certificate and checks the
  signature; pull requests from forks get no secrets and build ad hoc.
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
| `SIGNING_CERTIFICATE_P12` | yes | Base64 of the "Blink Release Signing" certificate and key as `.p12` |
| `SIGNING_CERTIFICATE_PASSWORD` | yes | Password of that `.p12` |
| `SPARKLE_PRIVATE_KEY` | yes | Base64 ed25519 key that signs updates; its public half is `SUPublicEDKey` in `scripts/Info.plist.in` |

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

### Release signing

Accessibility permission is tied to the code signature. An ad hoc signature changes
with every build, so each update would make users grant the permission again. Releases
are therefore signed with a self-signed certificate, "Blink Release Signing" (valid
until 2036), that stays the same across releases. It does not replace notarization:
users still need **Open Anyway** on the first install.

`scripts/import-signing-certificate.sh` imports it into a temporary keychain on the
runner and trusts it for code signing there. `scripts/check-signature.sh` fails the run
if the signature would not survive an update. The release workflow refuses to publish
without the certificate; CI signs with it on pushes to `main` so problems show up
before a release.

The certificate only exists in the secrets. If it is lost or replaced, every user has
to grant Accessibility once more; Blink clears its own stale entry, so they only need
to turn it back on. To create a new one:

```sh
cat > cert.cnf <<'CONF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Blink Release Signing
O = blink-macos
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
CONF
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem \
    -days 3650 -config cert.cnf
/usr/bin/openssl rand -base64 24 | tr -d '\n' > password
/usr/bin/openssl pkcs12 -export -inkey key.pem -in cert.pem \
    -name "Blink Release Signing" -passout file:password -out cert.p12
base64 -i cert.p12 | gh secret set SIGNING_CERTIFICATE_P12 -R blink-macos/blink
gh secret set SIGNING_CERTIFICATE_PASSWORD -R blink-macos/blink < password
rm cert.cnf key.pem cert.pem password cert.p12
```

Use `/usr/bin/openssl` (LibreSSL): `.p12` files from OpenSSL 3 defaults fail to import
with `security`.

When you join the paid Apple Developer Program, switch to a Developer ID certificate
(see Notarization); users grant Accessibility once more at that switch.

### Updates

Each release attaches `appcast.xml` next to the DMG. The app reads
`releases/latest/download/appcast.xml` and installs an update only if the DMG matches
the EdDSA signature in the feed, so only someone with `SPARKLE_PRIVATE_KEY` can ship
an update. The cask declares `auto_updates true`, so Homebrew leaves upgrades to the app.

If the key is lost, installed copies can no longer update themselves: users would have
to download a release once by hand. To create a key without storing it in the keychain:

```sh
nix shell nixpkgs#openssl -c sh -c '
openssl genpkey -algorithm ed25519 -out key.pem
openssl pkey -in key.pem -outform DER | tail -c 32 | base64 > private.key
openssl pkey -in key.pem -pubout -outform DER | tail -c 32 | base64'
gh secret set SPARKLE_PRIVATE_KEY -R blink-macos/blink < private.key
rm key.pem private.key
```

Put the printed public key in `SUPublicEDKey`.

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

3. Watch the Release workflow, then use **Check for Updates…** in an installed copy.

### Manual release

If CI is unavailable:

```sh
./scripts/make-dmg.sh
./scripts/make-cask.sh blink-macos
SPARKLE_PRIVATE_KEY=... ./scripts/make-appcast.sh blink-macos
gh release create v<version> build/Blink-<version>.dmg build/appcast.xml \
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
