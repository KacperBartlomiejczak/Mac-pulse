## What's New in MacPulse v1.3.1

### App Uninstaller
- Apps owned by the system (for example apps from the App Store) can now be removed. macOS asks for your administrator password, the same way Finder does, and the app goes to your Trash. Cancelling the password prompt leaves the app in place.
- If macOS blocks the removal, MacPulse opens **System Settings → Privacy & Security → App Management** and shows an **Open Settings** button, so you can allow MacPulse there.
- If an app with the same name is already in the Trash, the new one gets a numbered name instead of replacing it.

### Fixes
- Error messages in the Uninstaller and Startup Manager now follow the language chosen in MacPulse. Before, parts of them came from macOS in the system language.

### Quality
- Verified with **153 passing Swift Testing unit tests** across 41 suites.
