# FolderX

Save folders and jump to a file dialog.

Early developer build · macOS 14+ · Rust core · SwiftUI desktop

## Build and launch

Install stable Rust (1.80+) and Xcode 16 or newer with Command Line Tools. From this directory run

```sh
cargo test --locked
bash build.sh
open dist/FolderX.app
```

The build produces a local ad-hoc signed app for the current CPU. It is not notarized. The CLI works independently via `cargo run -- --help`. Use absolute paths in the desktop app. Development builds save editor blocks in local user defaults. Avoid entering secrets.

## Usage

```text
folderx list
folderx add <Folder>
folderx search <Query>
folderx open <Folder>
folderx dialog <Folder>
folderx forget <Folder>
```

Favorites live in ~/.folderx-favorites. Search matches characters in order. Dialog gives you four seconds to focus an open/save sheet before Cmd-Shift-G and path entry. Confirm manually. Requires Accessibility and Automation. Keyboard layouts and custom sheets may behave differently. No permanent Finder injection.

## Verification

Run the tests and try the first command on disposable data before daily use. CI builds the app on macOS and tests the Rust core on macOS and Linux. Device access and interactive permissions need manual testing. No telemetry or automatic startup.
