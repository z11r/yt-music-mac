# YT Music for Mac

A native YouTube Music player for macOS.

**[Download YT Music for Mac](https://github.com/z11r/yt-music-mac/releases/download/v0.1.0-preview.1/YT-Music-for-Mac-0.1.0-1-universal-preview.dmg)** for Intel and Apple silicon. Open the disk image, drag the app to **Applications**, then open it there.

This preview uses an ad-hoc signature. If macOS cannot verify the developer,
try opening the app once, then choose **Open Anyway** in **System Settings →
Privacy & Security** if you trust the download. Managed Macs may restrict this
option. [Apple's first-open guide](https://support.apple.com/en-us/102445)

The [preview release](https://github.com/z11r/yt-music-mac/releases/tag/v0.1.0-preview.1)
includes the checksum, matching source, and known limitations.

The preview includes filtered search and suggestions, discovery and
history, paginated collections, service lyrics, radio/autoplay, a sleep timer,
an editable queue, named saved queues, and local collection organization. Native
controls include a mini-player, menu bar player, dedicated playback windows,
configurable keyboard shortcuts, native Shortcuts actions, and scripting.
Google sign-in uses the app's own WebKit session. Remote ratings, playlist
edits, album saves, and artist follows remain disabled until their signed-in
checks pass. The [feature plan](docs/FEATURE_PLAN.md)
separates implemented behavior from remaining runtime checks.

## Compatibility

The target is macOS 14 or later, with native builds for Intel and Apple silicon.
The minimum version is still being tested. See the [compatibility notes](docs/COMPATIBILITY.md).

## Development

Install Xcode, then run:

```sh
brew bundle
Scripts/doctor.sh
Scripts/with-xcode.sh swift test --jobs 2
app_path="$(Scripts/build-app.sh)"
open "$app_path"
```

This creates an ad-hoc signed development app with separate storage from release
builds. A public notarized release requires an Apple Developer membership.

See [development setup](docs/DEVELOPMENT.md), the [roadmap](docs/ROADMAP.md),
[architecture](docs/ARCHITECTURE.md), [testing](docs/TESTING.md), and
[interface design](docs/DESIGN.md). [Native playback commands](docs/AUTOMATION.md)
are available for local automation.
See [keyboard shortcuts](docs/KEYBOARD_SHORTCUTS.md) for playback and navigation controls.

## License

[MIT](LICENSE). This is an unofficial project and is not affiliated with Google
or YouTube.
