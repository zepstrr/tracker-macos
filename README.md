# Tracker

Tracker is a local-first macOS app for keeping movie and book lists. It runs as a native SwiftUI app and stores its library on your Mac.

## Requirements

- macOS 14 or later
- Xcode Command Line Tools (for building from source)

Tracker has no required online services. Movie and book artwork lookup is optional and uses OMDb and Open Library when online.

## Run the app

Download and open the [Tracker v1.0.0 macOS disk image](https://github.com/zepstrr/tracker-macos/raw/refs/heads/main/release/Tracker-v1.0.0-macOS.dmg). In the Finder window, drag `Tracker.app` onto `Applications`. Then open Tracker from Launchpad or Applications.

The app is not notarized. If macOS blocks its first launch, Control-click Tracker in Applications and choose **Open**.

## Build from source

```sh
cd macos
swift build -c release
```

The executable is created at `.build/release/Tracker`. To run it directly:

```sh
.build/release/Tracker
```

## Use Tracker

- Switch between **Movies** and **Books** with the top-right mode button.
- Add movie titles and series; series and anime have season and episode progress fields.
- Add books and use Open Library search to fill author and cover when online.
- Search and filter the book list by reading status.
- Toggle light and dark appearance with the sun/moon button.
- Use **Library → Import JSON / Export JSON** to move a combined library.

## Data location and format

Tracker stores data at `~/Library/Application Support/Tracker/tracker.json`. The file contains both collections:

```json
{"movies": [], "books": []}
```

Keep a copy of this file as a backup. Legacy movie-array imports are accepted; exports contain both collections.

## Privacy

This repository contains no personal movie or book library, backups, or `.env` credentials. Your library stays in your per-user Application Support folder unless you explicitly export it.

## Platform

macOS only. Tracker does not include iOS, iPadOS, Windows, or web app packages.
