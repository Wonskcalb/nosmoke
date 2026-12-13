<div align="center">

<img src="NoSmoke/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="NoSmoke icon: a little nicotine patch with a cape">

# NoSmoke

**A quit-smoking companion for people on nicotine patches.**
Track the patch, pace the lozenges, ride out the cravings. No account, no server, no streak shaming.

![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue)
![Swift 5](https://img.shields.io/badge/Swift-5-orange)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-lightgrey)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

<table>
<tr>
<td width="20%"><img alt="Today: day counter, the patch character and today's lozenges" src="docs/today.png"></td>
<td width="20%"><img alt="Today, further down: the piggy bank, what is left in it and the total since the start" src="docs/piggy.png"></td>
<td width="20%"><img alt="Breathe: a ten-minute guided breathing timer" src="docs/breathe.png"></td>
<td width="20%"><img alt="Journal: log a craving by intensity and trigger" src="docs/journal.png"></td>
<td width="20%"><img alt="Plan: patch tapering steps, 21 then 14 then 7 mg" src="docs/plan.png"></td>
</tr>
<tr>
<td align="center"><sub><strong>Today</strong></sub></td>
<td align="center"><sub><strong>Piggy bank</strong></sub></td>
<td align="center"><sub><strong>Breathe</strong></sub></td>
<td align="center"><sub><strong>Journal</strong></sub></td>
<td align="center"><sub><strong>Plan</strong></sub></td>
</tr>
</table>

</div>

## Why

Nicotine replacement works best when it is used properly: a fresh patch every morning on a new spot, a step down every few weeks, and lozenges spaced out instead of chained. That is a lot of small bookkeeping on top of the hard part. NoSmoke does the bookkeeping, then gets out of the way.

The app is in French. The code and docs are in English.

## What's inside

- **Today.** How long since the last cigarette, how many you didn't smoke and what that kept in your pocket. Super Patch tells you whether today's patch is on and suggests where the next one goes, rotating through six sites so the skin gets a rest.
- **Lozenges, paced.** One tap per lozenge, a daily cap you set, and a two-hour recharge ring between doses. Micro, the little carrier, gets visibly loaded as the day fills up.
- **Cravings.** Everything for the moment a craving hits, on one screen. Log it in two taps: how strong (five clouds, from wisp to thunderstorm) and what set it off. Then breathe it out with a ten-minute paced timer (in 4 s, out 6 s) and a short list of things to do with your hands. After a few days, it shows when your cravings cluster and what triggers them most. A slip is logged as a fact, not a failure: the counter restarts and that's it.
- **Journal.** This week at a glance (cravings against last week, how many passed without a cigarette, smoke-free days, money taken out), then the history day by day.
- **Plan.** The usual 21 → 14 → 7 mg taper, four weeks each, fully editable. A reminder at patch time every morning, and another when a new step starts.
- **Widgets.** Home Screen (small, medium) and Lock Screen (circular, rectangular): day count, patch status, lozenges left.
- **Something growing.** A plant in a pot grows with the days, a piggy bank fills with the money kept (take some out when you treat yourself, the total since the start stays), the lungs recover milestone by milestone.

## Privacy

Everything stays on the phone. There is no network code at all: no analytics, no crash reporter, no sync. The state is one small JSON file in the app's App Group container, shared with the widget and nothing else. Delete the app and it's gone.

## Build it

Requires Xcode 16 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The Xcode project is generated, not committed.

```bash
brew install xcodegen
xcodegen generate
open NoSmoke.xcodeproj
```

Set your own signing team (copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig`, which is git-ignored) and, if you are not me, your own bundle ID and App Group: the app and the widget must share the group, or the widget stays empty. Then run the `NoSmoke` scheme on a device or simulator.

## Releasing

Every pull request runs the tests. Every push to `main` runs them, then builds the app and uploads it to TestFlight as a new build of the latest released version (the newest `vX.Y.Z` tag). Publishing a GitHub release with a `vX.Y.Z` tag on `main` does the same for that version, which is how a new version number starts:

```bash
gh release create v1.0.1 --generate-notes
```

There is nothing to bump: the tag gives the version, and the build number is the number of commits up to it.

One-time setup, in the repository's Actions secrets: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` (the contents of the `AuthKey_….p8`), from an App Store Connect API key with the **Admin** role, which cloud-managed signing needs.

`sh scripts/release.sh export` is the local dry run: same archive and signing, nothing sent.

## Layout

```
NoSmoke/          The app: Today, Cravings, Journal, Plan, onboarding, reminders
NoSmokeWidgets/   WidgetKit extension: Home Screen and Lock Screen widgets
Shared/           Model, persistence, the "Jardin" theme, and the characters
Shared/Characters Super Patch, Micro, the craving clouds, the garden — all drawn in SwiftUI
NoSmokeTests/     Unit tests for the taper logic
design/           HTML mockups and icon studies the UI was built from
Config/           Shared build settings; Local.xcconfig (git-ignored) holds your team id
project.yml       XcodeGen spec, the source of truth for the Xcode project
```

No third-party dependencies. The characters are vector drawings in SwiftUI, not image assets, so they animate and scale freely.

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Not medical advice

NoSmoke is a tracking tool, not a medical device. Doses, durations and health milestones shown in the app are general information. Follow the leaflet that came with your patches and talk to a doctor or pharmacist about your own plan. In France, [Tabac Info Service](https://www.tabac-info-service.fr) (39 89) offers free support.

## License

[MIT](LICENSE)
