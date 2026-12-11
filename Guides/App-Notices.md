# App notices

Part of the [PharenSDK guides](../README.md#guides).

The configuration can carry notices about your app — written by you in the console, shown by the
SDK with no code in your app. A notice that blocks the app is drawn as a full-screen cover, one
window per scene, above everything your app presents:

- **Update required** — this version may no longer be used. The cover's button opens your App
  Store listing in the app. It is shown only on an install from a store whose OS can run the update.
- **Retired** — this version or app has ended; the button leads to its successor, a web version
  or a help page.
- **Outage** — your service is unusable. The cover checks again by itself, and its **Try again**
  checks at once. It ends on its own about an hour after the platform last confirmed it.
- **Kill switch** — the break-glass for a build that is flooding your servers, compromised or
  corrupting data. See below.
- **Waiting room** — when you cap how fast launches are admitted, a launch over the cap waits
  behind a cover with no button and is let in as the platform admits it, or after a short wait with
  no answer.

A cover is in the person's language — your words where you wrote them, the SDK's own otherwise —
follows Dynamic Type at every size, is announced by VoiceOver and keeps it inside the cover,
respects Reduce Motion, and follows light and dark mode. It shows your app's icon and nothing
that names this SDK. Override any of the SDK's own words key by key in `Pharen.strings` (see
[Localization](Localization-and-Branding.md#localization)).

## Banners and sheets

A notice that does not block the app is drawn as a banner at the top of the screen or as a sheet
the person can swipe away, as you chose in the console for kinds that allow it:

- **Maintenance** — a banner announcing planned work.
- **Update available** — a banner or sheet whose button opens your App Store listing. It is shown
  only on an install from a store.
- **Outage** — a banner or a sheet, where you chose one rather than a cover.
- **Retired** — a sheet, where you chose one rather than a cover.
- **What's new** — a sheet shown once, on a launch shortly after the person updated into
  the version it names. A fresh install is not shown it.

One banner and one sheet show at a time, and a cover hides every banner and sheet while it
stands. A sheet counts against the prompt budget you set in the console the first time it
appears, like any other prompt the SDK draws; a banner does not.

The person can close either. A closed notice stays away for the rest of the launch and for the
cooldown you set (three days if you set none), and a What's new sheet is not shown again. Closing is
reported as `app.notice_dismissed`. Banners and sheets follow the same language, Dynamic Type,
VoiceOver and light and dark rules as covers. A banner appears in every scene of your app; a sheet
appears in the window the person is using.

## On a debug build

A debug build draws every notice as an App Store build would, so you see what your users will. Each
cover carries a small **Dismiss (debug build only)** button that sets the notice aside until the
next launch. A kill switch draws its cover and sets `killSwitch`, so you can try your app's
handling, but the SDK keeps collecting and sending. Release builds show no such button.

To see a notice you have just published, open the Developer panel's App section and press **Fetch
notices from the server**. It lists every notice this build holds, says why any of them is not
drawn, and previews each one in its own presentation. A debug build also checks for its
configuration each time it returns to the foreground, so a change you save usually arrives when you
switch back to the app. A release build checks at launch and at returns to the foreground, but not
every time.

**A failed check does not lift a cover.** A cover ends when an answer no longer carries it, when
the person updates or reinstalls the app, or when a notice's own limit runs out (the outage's hour,
the waiting room's short wait, a kill's long absence of contact) — not on a timeout, an error or a
platform restart. Every return to the foreground checks again, so a cover you lift releases people
the next time they open the app.

After the person updates the app, the notices cached for the old version are set aside until the
first answer for the new one, so a person who has just updated does not meet the old version's cover. The
first launch after an update reports the version it came from on `app.launch` as `updated_from`.

Showing a notice, pressing its button and closing it are reported as `app.notice_shown`,
`app.notice_action` and `app.notice_dismissed` under `telemetry`, gated like every event; an install that has not granted
`telemetry` shows the notice and reports nothing.

## The kill switch

A kill stops your app for everyone on the versions it names. While it holds:

- the SDK shows its cover and switches itself off exactly as `sdkKillSwitch` does — it captures
  nothing and sends nothing but its configuration fetch, which is how a kill is lifted;
- your app is told, so it can stop its own timers and network, which the SDK cannot stop for it:

```swift
if Pharen.shared?.appNotices.killSwitch != nil { syncEngine.stop() }
Pharen.shared?.appNotices.onKillSwitchChange = { kill in
    kill == nil ? syncEngine.start() : syncEngine.stop()
}
```

`killSwitch` is set from the first moment of a launch the kill names, and the callback runs on the
main queue each time it changes. It stays set while the device is offline, even when you wrote the
kill to stand aside offline, so work queued offline is not sent the moment the network returns.

With no answer from the platform, a kill is released only after a long absence of contact; a
permanent kill is not released that way. An update to a version the kill does not name, or a
reinstall, ends it.

A kill is a client-side control, not a security boundary: a build modified to remove or bypass the
SDK does not honor it. Anything your app sends before
`Pharen.start()` has already gone; your app's own networking keeps running behind the cover unless
it stops when told; and a device that cannot reach the platform does not learn of the kill. For a
compromised build, your own backend is the boundary: refuse that build's credentials.
