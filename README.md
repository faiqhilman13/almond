# Almond Clone

A small native macOS menu-bar dictation app inspired by Almond Voice.

Hold `fn`, speak, release, and the app transcribes your recording with Apple's Speech framework then pastes the cleaned text into the currently focused text field. `Cmd+Shift+Space` is included as a fallback trigger for keyboards or macOS settings where `fn` is not visible to third-party apps.

## Requirements

- macOS 14+
- Xcode command line tools
- Microphone permission
- Speech Recognition permission
- Accessibility permission
- Input Monitoring permission if macOS blocks global key events

## Build

```bash
./scripts/build.sh
```

The built app is written to:

```text
build/AlmondClone.app
```

## Run

```bash
open build/AlmondClone.app
```

On first launch, grant the requested permissions:

- Microphone: record while the hotkey is held.
- Speech Recognition: transcribe audio with Apple's Speech framework.
- Accessibility: listen for the global hotkey and paste into the active app.
- Input Monitoring: may be required by macOS for global `fn`/keyboard events.

If `fn` does not trigger recording, use `Cmd+Shift+Space`. Some keyboards and macOS keyboard settings reserve or hide `fn` before apps can observe it.

## Current Scope

- Native menu-bar app.
- Push-to-talk global trigger.
- Local Apple Speech transcription.
- Basic filler-word cleanup.
- Paste into the currently focused app.

## Known Limitations

- This uses Apple Speech rather than a bundled Whisper model, so exact offline behavior depends on Apple's on-device recognition support for the selected language and system setup.
- Pasteboard restoration currently preserves plain text only.
- The app is ad-hoc signed for local use, not notarized for distribution.
