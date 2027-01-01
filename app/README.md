# Island Dash for iPhone

The web game packed inside an app with [Capacitor](https://capacitorjs.com), so it plays offline. `build.mjs` copies the game from the folder above; change the game there, not here. `native.js` adds real vibration, respects the silent switch, and keeps a second copy of the saved game so iOS can't clear it.

| To | Do |
|---|---|
| Put the newest game in the app | `npm ci && npm run sync` |
| Open it in Xcode (26 or later) | `npx cap open ios`, pick your team under Signing, press Run |
| Raise the version | `MARKETING_VERSION` in `ios/App/App.xcodeproj/project.pbxproj` (the upload numbers each build itself) |
| Store text, answers, pictures | `store/` |

## Getting it into the App Store
1. Join the Apple Developer Program (99 USD a year).
2. At developer.apple.com, register the app ID `com.potcake.islanddash`. To use another one, change it first in `capacitor.config.json`, twice in `project.pbxproj`, and in `.github/workflows/iphone.yml`. It can't be changed after release.
3. In App Store Connect, make a new app with that ID. Fill it in from `store/listing.md`.
4. In App Store Connect, under Users and Access, Integrations, make an API key with the Admin role. In this repository's settings, under Secrets and variables, Actions, add: `ASC_KEY` (the text of the .p8 file), `ASC_KEY_ID`, `ASC_ISSUER_ID`, `APPLE_TEAM_ID`.
5. Merge this branch into main (GitHub only shows the button for workflows there). Then Actions, "iPhone app", Run workflow, tick "Send to TestFlight". Or use Product, Archive in Xcode on a Mac.
6. Try it on a phone through TestFlight, then press Submit for Review.

Before submitting: check that the ElevenLabs and Tripo plans the art and sounds were made on allow commercial use (see `CREDITS.md`).
