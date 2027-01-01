# Changelog

All notable changes to Kotohori. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow
[Semantic Versioning](https://semver.org/).

While working, add lines under **Unreleased**. At release time, rename it to the
new version and date, and start a fresh **Unreleased** above it.

## [Unreleased]

## [0.2.9] - 2027-01-02

### Added

- Dictionary updates now show under the bell when you open the app

### Fixed

- Popup messages now slide in and out smoothly
- Furigana on Anki cards now shows the kanji with the reading on top, for new cards


## [0.2.8] - 2026-12-30

### Added

- Auto model for Explain. Switches between free Gemini models when one reaches its limit
- More Gemini models to choose from, including ones for paid API keys
- Switch between Sentence and Paragraph inside the explanation in reader

### Changed

- Explain in reader now looks at more of the story, and says who is speaking when it can tell
- Explain paragraph now translates sentence by sentence
- Explain uses the Auto model by default, unless you already picked a model

### Fixed

- Sentences ending in ！？ or ！！ getting cut in half in reader, in Explain and Anki cards

## [0.2.7] - 2026-12-26

### Added

- Audio track option in player settings
- Screen stays on while reading

### Fixed

- Words with the reading in brackets, like 食（た）べる, can now be looked up
- Video continues after closing the add card popup
- Holding an arrow key skipping a chapter in reader
- Reader page count and saved position on pages with only pictures
- Adding a card getting stuck on bad Wi-Fi
- Android backup now saves settings and reading progress
- Undo messages staying on screen forever

## [0.2.6] - 2026-12-02

### Added

- Tap video length to change to show time remaining

### Fixed

- Kotohori Classic template not showing tables properly
- Video timestamp bug for video about an hour long

## [0.2.5] - 2026-11-27

### Added

- Reader book specific settings
- Images inside book can now be viewed in full screen; save, share, copy

### Fixed

- English books alignment fix
- Bugs causing player to open twice


## [0.2.4] - 2026-11-27

### Added

- Scrolling mode in reader

### Fixed

- Player freezing every few seconds for older devices

## [0.2.3] - 2026-11-22

### Added

- Player now supports video streaming in addition to local files.

### Fixed

- Card editor popup add card using the old popup

## [0.2.2] - 2026-11-20

### Added

- Player history
- Player videos can now be zoomed
- Quick add to anki button in popup dictionary

### Fixed

- Fixed player popup overlapping with play button

## [0.2.1] - 2026-11-19

### Fixed

- Fixed some Android devices states not configured properly causing player to crash


## [0.2.0] - 2026-11-19

### Added

- Reader📖: First version and implementation. Add your own DRM-free EPUB light novels and start reading.
- Tap on any word too look up and add to Anki or Explain the sentence with Google's Gemini AI

## [0.1.6] - 2026-11-17

### Added

- Book icon in word lookup now opens AnkiDroid's card browser to existing cards of the word in other decks

### Fixed
- Keyboard shortcuts such as Space work straight away after closing the word popup
- Fixed already mined cards not showing as already mined when using a different note type
- Tapping link niside dictionary popup now looks up word instead of popup white blank screen.
- Dictionary page light mode was showing dark background
- Adding a card shows an incorrect screenshot frame when video left the subtitle timeframe

## [0.1.5] - 2026-11-17

### Added

- Explain button. Translate the current subtitle line with context using Google's Gemini. Gemini API key required (Free to create). Choose between faster and more accurate models

## [0.1.4] - 2026-11-16

### Changed

- New app icon, with a themed version for Android 13+ themed icons

### Fixed

- "Playback error: Could not open codec" no longer stays on screen on some
  devices while the video plays fine

## [0.1.3] - 2026-11-15

### Added

- Copy scene button in the player: copies the frame on screen, with its
  subtitle, so you can paste it into a chat

### Changed

- The word popup in the player slides in and out instead of appearing and
  disappearing at once
- Pressing "Use this design" on the card design you already use no longer
  resets your field setup

### Fixed

- Subtitles sit on the picture instead of on the black bar under it when the
  video doesn't fill the screen
- Keyboard shortcuts such as Space work straight away after closing the word
  popup, instead of the first key press being lost
- The subtitle appearance preview shows the text at the size it will have
  next to the video, instead of looking bigger than in the player

## [0.1.2] - 2026-11-15

### Added

- Double-tap the left or right side of the video to skip 5 seconds back or
  forward; keep tapping to skip further

### Fixed

- Dictionary tags on cards no longer run together ("nounadverb") on Anki
  screens that drop the card's styling, such as AnkiDroid's card preview on
  some phones

## [0.1.1] - 2026-11-13

### Fixed

- Card editor shows the looked-up word in bold instead of raw `<b>` tags

## [0.1.0] - 2026-11-13

First beta.

### Added

- 🎬 **Player:** play your own videos with subtitle files or the subtitle tracks
  inside MKVs; automatic subtitle sync; keyboard shortcuts; pinch to fill the
  screen; a mini player when you press Home; resume where you left off
- 🔍 **Look up:** tap any subtitle word to look it up in Yomitan-format
  dictionaries; download Jitendex and others in the app
- 📇 **Mine:** one tap sends a card to AnkiDroid with the sentence, an audio
  clip, a screenshot and word audio; ready-made card designs
- 🔔 **Notifications:** the bell walks you through installing a dictionary and
  connecting AnkiDroid, and tells you when a new version is out

[Unreleased]: https://github.com/DuoX371/kotohori/compare/v0.2.9...HEAD
[0.2.9]: https://github.com/DuoX371/kotohori/compare/v0.2.8...v0.2.9
[0.2.8]: https://github.com/DuoX371/kotohori/compare/v0.2.7...v0.2.8
[0.2.7]: https://github.com/DuoX371/kotohori/compare/v0.2.6...v0.2.7
[0.2.6]: https://github.com/DuoX371/kotohori/compare/v0.2.5...v0.2.6
[0.2.5]: https://github.com/DuoX371/kotohori/compare/v0.2.4...v0.2.5
[0.2.4]: https://github.com/DuoX371/kotohori/compare/v0.2.3...v0.2.4
[0.2.3]: https://github.com/DuoX371/kotohori/compare/v0.2.2...v0.2.3
[0.2.2]: https://github.com/DuoX371/kotohori/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/DuoX371/kotohori/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/DuoX371/kotohori/compare/v0.1.6...v0.2.0
[0.1.6]: https://github.com/DuoX371/kotohori/compare/v0.1.5...v0.1.6
[0.1.5]: https://github.com/DuoX371/kotohori/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/DuoX371/kotohori/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/DuoX371/kotohori/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/DuoX371/kotohori/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/DuoX371/kotohori/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/DuoX371/kotohori/releases/tag/v0.1.0
