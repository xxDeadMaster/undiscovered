# UNDISCOVERED

Explore the real world. Reveal what you've never seen.

A native iPhone app in Swift, SwiftUI, MapKit, Core Location and SwiftData. **Phase 2** covers the
Earth in fog that opens over discovered hexagonal cells. GPS does not open cells yet: that is Phase 3, and the
app says so.

- iOS 17.0 or later, iPhone only, portrait
- Xcode 16 or later (the project uses folder-synchronized groups)
- One dependency, [H3](docs/H3.md), included as source. No account, no server

## Build without a Mac

Every push to `main` builds the app on one of GitHub's Macs (`.github/workflows/build.yml`). The run page then
has two downloads under **Artifacts**:

| Artifact | Contents |
| --- | --- |
| `UNDISCOVERED-unsigned-ipa` | The app, built for a real iPhone, not signed |
| `UNDISCOVERED-dev-unsigned-ipa` | "Undiscovered Dev": the same app plus test tools, installed separately |

Automated tests take longer, so they run only when asked: **Actions > Tests > Run workflow**, or a commit message
containing `[test]`. That run provides `test-results`, with the log and a screenshot of every screen.

### Install the IPA

iOS only runs signed apps. A sideloading tool such as Sideloadly or AltStore signs the IPA with your Apple ID
as it installs. With a free Apple ID the app stops opening after 7 days until you install it again. Your data
is kept if you install over the existing app with the same bundle ID and Apple ID.

The workflow never needs your Apple ID, certificates or passwords. Do not commit them; `.gitignore` blocks the
usual file types.

### Test the fog

Your real map stays fully fogged until Phase 3. To see openings, install **Undiscovered Dev** and follow
[docs/DEVICE-TESTING.md](docs/DEVICE-TESTING.md). Free Apple IDs allow three sideloaded apps at a time.

## Build with a Mac

Open `UNDISCOVERED.xcodeproj` and run. For a real device, set `DEVELOPMENT_TEAM` and a unique
`PRODUCT_BUNDLE_IDENTIFIER` in `Config/App.xcconfig`. From a terminal:

```sh
# Tests
xcodebuild test -project UNDISCOVERED.xcodeproj -scheme UNDISCOVERED \
  -destination "id=$(scripts/simulator-id.sh)"

# Unsigned IPAs in build/
scripts/package-ipa.sh
scripts/package-ipa.sh dev
```

## Editing the project

Xcode reads the source folders directly. Add, move or delete a `.swift` file under `UNDISCOVERED/`,
`UNDISCOVEREDTests/` or `UNDISCOVEREDUITests/` and it is picked up, with no project file edit. Version number,
bundle ID and team are in `Config/App.xcconfig`; permission wording is in `Config/Info.plist`.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the code fits together and where later phases connect.
