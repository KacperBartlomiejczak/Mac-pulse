## What's New in MacPulse v1.3.0

### Duplicates & Old Files Finder
- New **Duplicates** section finds identical files in your home folder (excluding `~/Library`) or any folder you choose. It considers files of 1 MB and up.
- It compares files by size first, then by the first 64 KB, then by a full SHA-256 hash. Only files that might match get read in full.
- Within each group the oldest file is marked **Original**, and the other copies are preselected. You can never select every copy in a group.
- The **Old files** tab lists files of 50 MB and up that haven't been opened for 3, 6, or 12 months. It uses Spotlight's last-used date together with modification and creation dates.
- Includes Quick Look and Reveal in Finder. Files always go to the Trash, and you confirm first.
- Skips iCloud files that aren't downloaded, app bundles, and other packages.

### App Uninstaller
- Removes apps together with their leftovers in `~/Library`: Application Support, Caches, Preferences, and more.

### Startup Manager
- Lists Login Items and LaunchAgents and lets you turn them off.

### Quality
- Verified with **146 passing Swift Testing unit tests** across 39 suites.
