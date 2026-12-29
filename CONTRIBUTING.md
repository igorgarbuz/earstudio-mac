# Contributing to ES100 Control

Bug reports, documentation fixes, tests, and focused code changes are welcome. This is an independent community project for discontinued EarStudio hardware; support for every device and firmware version is not established.

## Licensing contributions

Contribute under the [license of each affected component](README.md#license). The macOS app and shared code use MIT, even when the iOS app uses that code. The iOS app and its tests use GPL-3.0-only.

For GPL-covered changes that ship in the official iOS app, each contributor must also confirm the separate App Store grant in the PR template. Contributors retain copyright. If you cannot grant those rights, say so in the PR. Maintainers must keep GPL-only contributions out of official App Store builds unless separately cleared. Test-only changes need no additional grant.

## Issues and feature requests

Anyone with a GitHub account can open an [issue](https://github.com/igorgarbuz/earstudio-mac/issues). Search existing issues first, then use the bug report or feature request form when appropriate. Blank issues remain available for other topics.

For bugs, include the app version or source commit, iOS/macOS version, iPhone model or Mac architecture, EarStudio model and firmware (if known), reproduction steps, expected behavior, and the exact error. State whether you used a physical device or demo mode.

Inspect diagnostics and screenshots before posting. Remove device authentication keys, Bluetooth addresses, serial numbers, usernames, and personal paths. Never attach `device-keys.json`. Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## Development setup

To build and test with the project's tested toolchain, use macOS 15.6 or newer and a full Xcode 26.3 installation. The built app supports macOS 14 or newer. Select the installation under **Xcode → Settings → Locations → Command Line Tools**. There are no third-party Swift package dependencies.

1. Fork the repository on GitHub.
2. Clone your fork and create a branch for the change:

   ```sh
   git clone https://github.com/YOUR_USERNAME/earstudio-mac.git
   cd earstudio-mac
   git switch -c fix/describe-your-change
   ```

3. Open `EarStudioCompanion.xcodeproj`, choose the **EarStudioCompanion** scheme and **My Mac**, then run with **⌘R** or test with **⌘U**.

From the repository root, the CI-equivalent commands are:

```sh
swift test --package-path Packages/EarStudioKit
./Tools/build.sh test
./Tools/build.sh build --ad-hoc
./Tools/build-ios.sh build
./Tools/build-ios.sh test
```

`swift test --package-path Packages/EarStudioKit` runs headless protocol, session and control-binding tests. The Xcode suite covers macOS integration and connection lifecycle with simulated transports, and the Release build includes Apple Silicon and Intel architectures. Tests and the explicit `--ad-hoc` CI build need no developer account or signing certificate. Default macOS Release builds and archives require Developer ID Application signing; see [signing setup](Docs/Maintaining.md#signing-local-builds). Generated outputs stay in the ignored `.build/`, `build/`, and `dist/` directories.

Run `python3 -m unittest discover -s Tools/tests -v` when changing device installation or signing tooling. These tests use synthetic device/certificate data and do not sign or install apps on a phone.

Both checked-in Xcode projects are generated. After adding, removing, or renaming
files, run the following **before committing or updating a PR**:

```sh
./Tools/regenerate-projects.sh
# Review and stage the source changes and both generated projects.
git add EarStudioCompanion.xcodeproj EarStudioiOS.xcodeproj
./Tools/regenerate-projects.sh --check
```

Both projects include the entire `Tools/` directory, so adding a shell script or
Python test requires regenerating **both**, even without app source changes.
`--check` regenerates the projects and fails if they differ from the Git index;
it leaves the generated changes available for review. CI uses the same command
on a clean checkout. Run it after your final file additions, not just at the
start of development. Keep build settings in the platform `.xcconfig` files;
regeneration replaces manual project and scheme edits.

## UI development without hardware

Both apps accept `--demo` as a launch argument in **Debug builds only**. In Xcode,
add it under **Edit Scheme → Run → Arguments → Arguments Passed On Launch**.
This loads editable sample device state without Bluetooth; the status identifies
demo mode. There are no demo buttons or menus. Relaunch without the flag to return
to normal operation. Release builds ignore `--demo`. The iPhone UI tests pass it
automatically, and session tests can still construct `DeviceSession(demo: true)`.

## Preparing a pull request

- Keep a PR focused on one change. Discuss larger features in an issue first.
- Add meaningful regression tests for behavior changes. Documentation-only changes need no new tests.
- Regenerate both projects and run `./Tools/regenerate-projects.sh --check` after staging.
- Run the relevant tests and build commands above; explain anything you could not run.
- For device-facing changes, document what comes from protocol evidence, simulated tests, or physical observations. Include hardware/firmware details for any physical testing. Automated tests do not establish compatibility with every device or firmware.
- Preserve write confirmation and queue behavior; do not add automatic retries of device settings writes without discussing their consequences.
- Keep vendor binaries, decompiled code, generated outputs, authentication keys, and personal device data out of the repository. See [Docs/Provenance.md](Docs/Provenance.md) for the evidence boundaries.
- Update user-facing documentation when behavior changes. Preserve the distinction between independently authored work and third-party reference material described in the [README](README.md#license).

Push your branch to your fork and open a PR targeting `igorgarbuz/earstudio-mac:main`. Use the PR template to explain the problem, resulting behavior, and validation.

## Review and CI

Igor (`@igorgarbuz`) is the maintainer and code owner for all files. Contributions require his approval and he performs merges. Contributors use forks without receiving write access to the upstream repository. Everyone may comment and review publicly; those reviews do not replace the maintainer's required approval.

`main` requires PRs, resolved review conversations, and the **Core tests** and **macOS build and tests** checks. New changes dismiss stale approvals. CI runs on PRs targeting `main` and on pushes to `main`, with read-only token permissions and no repository secrets. Workflows from outside contributors wait for maintainer approval; this workflow approval is separate from code review.

Maintainer-authored PRs still go through CI and a PR. GitHub does not allow authors to approve their own PRs, so the maintainer has a PR-only bypass of the review ruleset. See [Docs/Maintaining.md](Docs/Maintaining.md) for the settings and release process.

Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Code ownership and sharing

Read [Architecture](Docs/Architecture.md) before adding shared or platform-specific code. Put shared behavior in the appropriate package module, never add package source files to an app target, and load shared imagery through `EarStudioAssets.bundle`. Keep desktop navigation and Bluetooth APIs under `Apps/macOS`. The iOS package compile check does not validate a real iPhone connection.

For iPhone work, see [iOS development](Docs/iOS.md). Regenerate `EarStudioiOS.xcodeproj` with `python3 Tools/generate_ios_project.py` when adding app/test sources. Run `./Tools/build-ios.sh test` on a compact and a larger iPhone simulator before claiming UI compatibility.
