# Field diagnostics

Part of the [PharenSDK guides](../README.md#guides).

`Pharen.shared?.diagnostics` keeps a bounded window of the app's recent network requests (the
SDK's own calls included, labeled) and assembles a **diagnostic bundle** to accompany a
feedback report or a crash: the recent-request window, the person's attachments, and the
window recovered from a run that did not finish, which the next launch attaches to the newest
stored crash. A diagnostics failure does not block a submission: with diagnostics off, refused by consent, or
nothing to report, a submission proceeds without a bundle.

Two kinds of thing ride a report. **Attachments** are what a person attaches and reviews
before sending — the frame captured at the trigger and any pictures they pick — and every
`attachments` setting, compiled, served or at runtime, governs those alone. The network
trace, breadcrumbs and app context are **diagnostics** the SDK gathers, governed by
`enabled` and, for the trace, `network.enabled`; turning attachments off leaves them riding.
A compiled `network.enabled = false` is a capture ceiling: served configuration does not turn
that trace on.
Breadcrumbs have no switch of their own: they ride every report, under `telemetry`.
`crashTrace` is the trace a crash report carries: a trigger, not a part, and distinct from
`crashReporting.enabled`, which installs the crash handlers.

```swift
guard let diagnostics = Pharen.shared?.diagnostics else { return }   // nil until start, or with no key
diagnostics.recordNetwork(metrics: taskMetrics)             // route your own URLSession here, or use PharenURLSessionDelegate(diagnostics:)
diagnostics.networkFilter = { $0.url?.host != "payments.myapp.example" }
diagnostics.settings                                 // PharenDiagnosticsSettings in force, remote overrides folded in
diagnostics.attachmentAvailability                   // would a report opened now offer pictures — and if not, why
diagnostics.carries(.networkTrace)                   // would a report opened now carry this part (false for one it does not carry)
diagnostics.setAttachmentsEnabled(false)             // pictures off on this install, persisted; only ever narrows
```

Capture is on by default (`PharenDiagnosticsSettings()`: network and crash traces, up to 5
pictures of 800 KB each) — **but the SDK does not hook `URLSession`**. The network trace holds
only what your app routes to it: hand each session's metrics to `recordNetwork(metrics:)`
from your own task delegate, or give the session `PharenURLSessionDelegate(diagnostics:)`.
Without either, a report's network trace is empty. The compiled settings are `config.diagnostics` in the start block,
nested by part: `enabled`; `network` (`enabled`, `maxEntries`, `maxAgeSeconds`, `maxTraceBytes`);
`crashTrace` (`enabled`, `maxEntries`, `maxAgeSeconds`); `attachments` (`enabled`, `maxCount`,
`maxBytes`, `maxLongestEdgePixels`, `minQuality`, `fallbackLongestEdgePixels`); `upload`
(`cellularMaxBytes`, `escalateAfterHours`); and one ceiling beside
the parts, `maxBundleBytes` for the whole submission. The parts are spelled the way remote config's `diagnostics` section is, so the line
you write reads as the document an organization serves — `enabled`, `network.enabled`,
`network.maxEntries` / `max_entries`, `network.maxAgeSeconds` / `max_age_seconds`,
`upload.cellularMaxBytes` / `cellular_max_bytes`, `upload.escalateAfterHours` / `escalate_after_hours`,
`crashTrace.enabled` / `crash_trace.enabled`, `attachments.enabled`, `attachments.maxCount` /
`max_count`; everything else is compiled only. A served field overrides its compiled one,
field by field — except two that only narrow: a served `attachments.max_count` does not raise the
compiled count, and a compiled `attachments.enabled = false` is not turned on by a served value.
The picture count and size and the bundle sizes are the platform's ceilings, and a served
picture count may lower the compiled one, not raise it. A value written in code past a bound
is held to it and logged as a warning, naming the field. Uploads follow `PharenUploadPolicy` — by default a
bundle under 2 MiB goes on any connection, and a larger one waits for an unmetered path, up to 24 hours.

Mark what must stay out of a captured frame: `.pharenPrivacyMask()` on a SwiftUI view, or
`view.pharenPrivacyMask = .blockCapture` on a `UIView`. While a marked view is on screen, no
picture of the screen is taken: the report opens without a thumbnail, the person can still add
a picture of their own, and the report records why (`privacy_mask`) for you to see in the
console. A marked view counts as on screen while it is in the view tree, not hidden and not
fully transparent. A SwiftUI view with the mask that is `.hidden()`, or
inside `drawingGroup()`, has no view in the tree for the SDK to find, so while it is in the layout
no picture is taken at all. Leave a private view out of the layout (`if`) rather than hiding it,
and keep it outside `drawingGroup()`. The SDK logs a warning naming this case when it refuses.

To keep the rest of the screen, cover just the view instead: `.pharenPrivacyMask(.coverRegion)`,
or `view.pharenPrivacyMask = .coverRegion`. Its rectangle is filled before encoding. The fill
covers the view's layout frame and nothing drawn outside it, so apply the mask before any
`offset`, `rotationEffect` or `scaleEffect`, and clip content that may overflow; a covered view
inside `drawingGroup()` is not found, so no picture is taken. No picture is taken while a
view controller transition is in flight or the view is animating either, since its rectangle is
not where its pixels are.

The mask does not apply to a picked photo, and a region you did not mark is captured. The capture is the SDK's own, taken by
its reporting sheet; there is no call to take one yourself, and no way to attach a picture except
through the sheet.

On the form, people can tap an attachment to see it full size. They can draw on
images, pixelate regions to obscure what is under them, and undo or redo edits before
saving. The image is sent as one flattened picture with the drawing and pixelation in it.
**Take screenshot** returns them to the app with a shutter; the image appears in
the same report when they take it. The shutter and the record button take your
brand's accent color when one is set.

Set `config.diagnostics.attachments.screenRecording.enabled = true` to offer
**Record screen** and let people choose videos from Photos. Clips are silent,
up to 30 seconds, and share the attachment count and byte limits. In-app
recordings follow your privacy masks on every frame. While a screen can't be
captured safely, the clip shows a blank frame in its place and keeps recording.
Each frame shows where the person touched, except on or beside a covered view;
a touch on a covered view, or on a screen that can't be captured, is not shown,
even after the view goes away.
Recording pauses while the app is interrupted, by Control Center or a system
alert for example, and stops, keeping the clip, if the person leaves the app.
People can play or remove a clip before sending their report.

## Pictures: the `health` purpose, the block, and the switch

Every part of a bundle has a purpose, resolved with
`PharenBundlePartKind.consentPurpose(trigger:)`: network traces and breadcrumbs use
`telemetry`; pictures use `content`. App context inherits its parent's purpose: `content`
for feedback, `telemetry` for crashes. The SDK supplies no app-context bag and
has no public setter for one. A part whose purpose is not granted is left out before its
producer is read. Pictures are the one part whose default is derived
from consent: **where the person has granted `health`, they start off**, because a frame from
an app that asks for that consent is likelier to show someone other than the sender. A health
app masks first, then turns pictures on where a reviewer sees it:

```swift
Pharen.start(granting: [.telemetry, .behavioral]) { config in
    config.diagnostics.attachments.enabled = true   // we mask, therefore we capture
}
```

— or for the whole app, `diagnostics.attachments.enabled: true` in remote config, the same
spelling. A choice made either way beats the default. A served `false` stops a
build that compiled `true`, and a served value decides for a build that compiled no choice; a
compiled `false` turns pictures off for any app, and no served value turns them back on — only a
build without that line can.

`setAttachmentsEnabled(false)` turns pictures off on this install at runtime — persisted
across launches, and it only **narrows**: `true` hands the answer back to the setting and to
consent, never past them. That makes it safe to wire to a settings switch a person flips, and
the choice stays on the device. `attachmentsEnabled` reads the switch.

Read the forecast, not the flag, to know what a report would carry:

```swift
switch Pharen.shared?.diagnostics.attachmentAvailability {
case .available:              showAttachButton()   // the frame and the picker are offered
case .offBySetting:           hideAttachButton()   // attachments.enabled false (compiled or served), diagnostics off, a count of zero, the kill switch, or report withholding
case .offByConsent:           hideAttachButton()   // pictures may not leave under content — no picture
case .offByRuntimeSetting:    hideAttachButton()   // setAttachmentsEnabled(false) on this install
case .offByDefaultForHealth:  hideAttachButton()   // health granted, no choice made — mask, then turn on
case nil:                     hideAttachButton()   // the SDK is off
@unknown default:             hideAttachButton()   // a reason a later SDK adds: offer nothing it cannot name
}
```

When several reasons hold, the one named is the one to change first. The report sheet reads
the same answer for its frame and its picker, and the report records the same reason. `isCollecting`
reports whether diagnostics collection is on, before report withholding and individual part
consent. `carries` and picture
availability also check whether a report is currently allowed.
