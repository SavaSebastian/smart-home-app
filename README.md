# Smart Home App

Personal iOS controller for the house's smart devices — robot vacuum, washing
machine, heating/thermostat — built as a thin client over **Home Assistant**.

```
iPhone app ──REST──► Home Assistant ──► vacuum / washer / thermostat
   ▲                     (hub)
   └── unsigned IPA from GitHub Actions (macOS runner, free)
       signed on Windows by Sideloadly, kept alive by SideStore
```

## Why this shape

- **Home Assistant is the integration layer.** Every device brand has an HA
  integration, so the app only ever speaks to *one* API
  (`GET /api/states`, `POST /api/services/...`). Adding a new device later =
  add an integration in HA; the app picks it up automatically (entity-driven UI).
- **No Mac needed.** The Xcode build runs on a free GitHub Actions macOS
  runner and produces an **unsigned** `.ipa`. Sideloadly (Windows) does the
  real signing with a free Apple ID; SideStore keeps it alive (no 7-day ritual).
- **XcodeGen, not a checked-in .xcodeproj.** The repo holds `project.yml`;
  CI regenerates the project. No merge conflicts, no Xcode version churn.

## Repo layout

| Path | What |
|---|---|
| `project.yml` | XcodeGen spec (target, iOS 17+, ATS exception for LAN http) |
| `SmartHome/` | SwiftUI app source |
| `.github/workflows/build-ipa.yml` | CI: XcodeGen → xcodebuild → unsigned IPA artifact |
| `ha/` | Home Assistant side: docker-compose + setup notes |

## Build pipeline (the loop)

1. Edit code, `git push` to `main`
2. GitHub Actions builds on a macOS runner (~3 min)
3. Download `SmartHome-unsigned` artifact from the workflow run
4. Sideloadly: drop the IPA on your phone → signed & installed
5. SideStore takes over all future refreshes automatically

> **Free-tier note:** a private repo gets ~200 macOS minutes/month (10x
> multiplier) ≈ 6–8 builds. A **public repo is unlimited** — flip it if you
> iterate a lot. The app on your phone stays private either way.

## Free Apple ID budget

3 sideloaded apps **per device, per Apple ID** (SideStore counts as one):

1. SideStore
2. Smart Home app
3. Gym app (later, from the Unity project in `E:\Gym Tracker`)

App *extensions* (widgets etc.) each consume a slot. Wife's Apple ID = a
second, independent pool of 3.

## Day-1 install checklist (once, per phone)

1. **Drivers** — already present (Apple Mobile Device Service runs on this PC)
2. **Sideloadly** → `E:\Tools\Sideloadly\Sideloadly.exe`
3. Connect iPhone by USB, trust the computer
4. Sideloadly → enter your Apple ID → drag **SideStore**'s IPA in → start
   (SideStore IPA: download from the SideStore GitHub release)
5. On the phone: Settings → General → VPN & Device Management → trust the
   profile; Settings → Privacy & Security → **Developer Mode** → on → reboot
6. Open SideStore → sign in with the same Apple ID → enable **LocalDevVPN**
   when prompted
7. In SideStore: **➕ → Install from URL/file** → point at the
   `SmartHome-unsigned.ipa` (copy it to the phone via Files, or serve it from
   the HA box / any LAN URL)
8. Done — SideStore refreshes everything over Wi-Fi from now on

Repeat 3–8 on the second iPhone (own Apple ID or the same one — both fine).

## Home Assistant side

See [`ha/README.md`](ha/README.md): run the hub, add the three device
integrations, create a long-lived access token, paste it into the app.

## Roadmap

- [ ] WebSocket streaming (live state instead of pull-to-refresh)
- [ ] Per-brand polish once device models are known (vacuum map, washer cycles)
- [ ] Home-screen widget — *costs a slot in the 3-app budget; use the wife's
      Apple ID pool or a paid account if it bites*
- [ ] Gym app (Unity, `E:\Gym Tracker`) through the same unsigned-IPA pipeline
- [ ] Optional: $99/yr developer account → TestFlight, 1-year signing, no limits