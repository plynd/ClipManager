# Changelog

All notable changes to ClipManager will be documented here.

## [Unreleased]

## [0.2.0]

### Added

- Automatic paste into the previously active application.
- Global keyboard shortcut (⌘⇧V).
- Floating clipboard panel near the mouse cursor.
- Multi-monitor support and screen boundary detection.
- Accessibility permission onboarding.
- Escape key support for dismissing clipboard windows.
- Automatic dismissal on outside clicks.

### Changed

- Refactored clipboard and permission handling.
- Separated presentation logic from application services.
- Lowered minimum deployment target to macOS 14.
- Added SwiftUI previews for different interface states.

### Fixed

- Prevented automatic paste when clipboard writes fail.
- Fixed menu bar icon appearing during SwiftUI previews.

## [0.1.0]

### Added

- Native macOS menu bar integration.
- Clipboard popover.
- Clipboard text monitoring.
- History of up to 50 entries.
- Duplicate detection.
- Clipboard item selection and recopying.
