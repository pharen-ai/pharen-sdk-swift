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
pictures of 800 KB each) — **but by default the SDK observes only the sessions your app routes to
it**. Route a session by handing its metrics to `recordNetwork(metrics:)` from your own task
delegate, or by giving it `PharenURLSessionDelegate(diagnostics:)`. With
`config.diagnostics.network.automatic.enabled = true`, the SDK also observes your app's in-process
sessions on its own — `URLSession.shared` and sessions built from `.default` or `.ephemeral` —
and both ways of routing still work. A request to a route listed for
[request details](#request-details-headers-and-bodies-for-the-routes-you-name) is observed whether
or not automatic observation is on. Neither automatic observation nor a listed route reaches a
background session, a stream or WebSocket task, or a request to anything but http or https; those
reach the trace only when your app routes them. Without any of these, a report's network trace
holds only the SDK's own requests, labeled. Use
[URL path masks](Configuration.md#mask-app-specific-url-path-segments) to hide app-specific
identifiers in traces, crash windows, and request-detail headings on named hosts.
The compiled settings are `config.diagnostics` in the start block,
nested by part: `enabled`; `network` (`enabled`, `maxEntries`, `maxAgeSeconds`, `maxTraceBytes`,
`automatic`, `detail`, `pathMasks`); `crashTrace` (`enabled`, `maxEntries`, `maxAgeSeconds`); `attachments`
(`enabled`, `maxCount`, `maxBytes`, `maxLongestEdgePixels`, `minQuality`,
`fallbackLongestEdgePixels`); `deviceProfile` (`enabled`); `logs` (`enabled`, `systemLog`); `steps`
(`enabled`, `onScreenText`); `upload` (`cellularMaxBytes`, `escalateAfterHours`); and one ceiling beside
the parts, `maxBundleBytes` for the whole submission. The parts are spelled the way remote config's `diagnostics` section is, so the line
you write reads as the document an organization serves. The served section reads `enabled`;
`network.enabled`, `network.maxEntries` / `max_entries`, `network.maxAgeSeconds` / `max_age_seconds`,
`network.automatic.enabled`, `network.detail.enabled`, and `network.detail.everything.enabled` for a
host route that keeps everything; `crashTrace.enabled` / `crash_trace.enabled`;
`attachments.enabled` and `attachments.maxCount` / `max_count`; `deviceProfile.enabled` /
`device_profile.enabled`; `logs.enabled` and `logs.systemLog.enabled` / `system_log.enabled`;
`steps.enabled` and `steps.onScreenText.enabled` / `on_screen_text.enabled`; and
`upload.cellularMaxBytes` / `cellular_max_bytes` and `upload.escalateAfterHours` /
`escalate_after_hours`, with `upload.override`, served only, which changes how bundles upload until
its `until` time. Everything else is compiled only. A served switch narrows what your build
compiled: a served `false` turns its part off, and a served `true` does not turn on a part your
build turned off. `attachments.enabled` and `deviceProfile.enabled` can be left `nil`, and then the
served value decides either way. The network window's `max_entries` and `max_age_seconds` take the
served value, held to the window's bounds, and the `upload` thresholds take it field by field.
The picture count and size and the bundle sizes are the platform's ceilings, and a served
picture count may lower the compiled one, not raise it. A value written in code past a bound
is held to it and logged as a warning, naming the field. Uploads follow `PharenUploadPolicy` — by default a
bundle under 2 MiB goes on any connection, and a larger one waits for an unmetered path, up to 24 hours.

## Request details: headers and bodies for the routes you name

The network trace is metadata: host, path pattern, method, status, sizes and timing. For a
request that went wrong, a report can also carry what was sent and received, for the routes your
build lists and no others. Listing a route turns it on, unless your build sets
`detail.enabled = false`, and where the person granted `health` or `location` it stays off unless
your build sets `detail.enabled = true` (below). Nothing is kept by default:

```swift
config.diagnostics.network.detail = PharenNetworkDetailSettings(
    routes: [
        .host("api.myapp.example", excluding: ["/v1/auth"]),
        .path("api.myapp.example", "/v1/orders/{id}", requestBody: true, headers: ["X-Request-Id"]),
    ],
    redaction: { entry in
        var entry = entry
        entry.responseBody = entry.responseBody.map { $0.replacingOccurrences(of: "internal", with: "") }
        return entry
    }
)
```

- **Which requests.** A route names its host exactly, as a name or an IPv6 address; a port, a
  scheme, credentials or a trailing dot refuses the route. A request is read from the whole URL it
  ended at, resolved against the base URL it was made relative to, and a request that ended on a
  port other than its scheme's default matches no route:
  - `.host(_:excluding:)` matches every path on the host except the path prefixes you exclude.
    `/v1/auth` leaves out `/v1/auth` and every path below it, and not `/v1/authors`.
  - `.path(_:_:)` matches one path pattern against the request's whole path, case aside. `{id}`
    stands for any one segment; every other segment,
    an identifier included, stands only for itself, so `/api/2/orders` matches `/api/2/orders`
    alone. A segment in braces other than `{id}` refuses the route.
  - An excluded path matches case aside, and an identifier in it stands for any identifier.
  - Paths are matched as the request's URL spells them, never decoded or resolved. A request whose
    URL holds a percent-escape, a `;`, a `//`, a `.` or `..` segment, a user name or password, or a
    host ending in a dot keeps nothing on any route, and its trace entry says which. That includes
    a path the URL escapes because it holds a space or a character that is not ASCII. A path
    pattern or excluded path holding any of those, or a character a URL's path does not carry as
    written (a `?`, a `#`, a space, one that is not ASCII), refuses the route.
  - An excluded path is kept for no route, a `.path` route included, and holds on every port. A
    `*` anywhere is refused, and the refusal is logged.
  - An exclusion matches the path only. A request your server tells apart by its query, a header
    or its body, such as one `/graphql` path serving every operation, is left out only by
    excluding its whole path, or kept only by listing it with `.path` in place of a host route.
- **What is kept.** By default, the response's body for a status of 400 or above or a request
  that failed. A `.path` route can add the request's body (`requestBody`) and successful requests
  (`successfulRequests`). Headers are `Content-Type`, `Content-Length` and the names a route
  lists. At most `maxBodyBytes` of each body is kept, 32 KiB at most. Where more requests are held
  than a report can carry, the report takes the newest and marks its request details `truncated`.
- **Which bodies are captured.** The SDK captures a body when it is sent as text and all of it
  reads as a JSON object or array, or as a form whose `Content-Type` says so. The SDK omits HTML,
  XML, plain text, JSON it cannot read to its end, and bodies over 512 KB. The report still shows
  the request, its status and headers, and why the body is missing.
- **Keeping everything on a host.** `.host(_:excluding:everything: true)` keeps every request on
  the host that no exclusion and no path route claims: both bodies, successful requests and every
  header except the two never kept, each still through the deny-list and your redaction. Only the
  first host route listed for a host is used. A debug build logs it when the SDK starts, and the
  build's configuration snapshot reports it. A served withdrawal narrows what is kept from then on;
  what was already kept waits out its time and is still shown on the form, where turning request
  details off drops it.
- **A redirected request** keeps nothing when any URL it was sent to, the first or a redirect, is
  a path you excluded. Otherwise it is kept under the URL it ended at: its response only when a
  listed route matches that URL, and nothing of the request your app sent, headers or body, since
  that went to another URL. The report marks it as redirected.
- **A refused route.** A route that cannot be read is refused and logged, by its place in the
  list. A host route refused for any reason refuses every other route on its host too, since what
  it meant to exclude cannot be read, and when its own host cannot be read (a `*`, a port, a
  scheme, credentials, a trailing dot, an empty host or label, or any character a host name does
  not carry) it refuses every route. Every later change to the same settings value's routes is
  refused the same way, a whole new list included; a new settings value starts without it.
- **Under `health` or `location`.** Where the person has granted either, request details start
  off, as pictures do (below), keeping everything included. Set `detail.enabled = true` to keep
  them under those grants too; the person still reads them on the form and can remove them.
  `false` keeps nothing, and a served value does not turn them on.
- **What is never kept.** `Authorization` and `Proxy-Authorization`, even if a route or your
  redaction names them. A value whose header name, JSON key or form field names a credential
  (`token`, `password`, `secret`, `api_key`, `access_key`, `private_key`, `cookie`, `session_id`
  and the like) is replaced with `[redacted]` before your redaction runs. Your redaction runs
  last. It can edit captured headers and bodies or return `nil` to drop the request. The SDK
  preserves the reason for a body it omits. Apply your own redaction to replacement values.
- **Where it waits.** In memory only, for at most 48 hours and 2 MB, apart from what a crash
  reads. It is dropped when the person withdraws `content` consent, when request details are
  turned off, and when the identity is reset. A crash never carries it.
- **What the person sees.** The report form lists **Request details** under Diagnostics. The
  person can open it to read every request, its headers and its bodies as they would be sent, and
  remove it from the report. It rides only inside a report the person sent, under `content`
  consent.
- **How it is read.** The SDK observes a request to a listed route whether or not automatic
  observation is on, and never loads a request itself. It reads what the platform hands an
  observer:
  - The data a session delivers to its delegate.
  - The body a completion handler is handed, read after your handler has run.
  - The body your app set on the request.

  While a request runs, its task's `delegate` reads as the SDK's observer, and every delegate
  call still reaches your task's or session's delegate, once and unchanged. A body the SDK cannot
  see is marked in the report with why:
  - a request body sent from a stream or given to an upload task;
  - a response written to a file;
  - a response delivered to an `async` call;
  - a request that was redirected.

  Background sessions, stream and WebSocket tasks are never observed.
- **Which requests the trace marks.** While request details are on, a trace entry for a request
  whose route is not listed, whose path you excluded, that ended on a port other than its
  scheme's default, or that was sent to a URL that is not plain, says its contents were not kept
  and why.
- **Served configuration** can turn request details off (`network.detail.enabled`) and a host
  route's `everything` off (`network.detail.everything.enabled`), never on, and changes nothing
  else about the routes.

Cover both in your privacy notice: a response body can hold whatever your server sends.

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

On the form, people can tap an attachment to see it full size. They can crop
images to what they mean to show, draw on them, pixelate regions to obscure what is under
them, and undo or redo edits before saving. The image is sent as one flattened picture with
the crop, drawing and pixelation in it. A photo the person picks or takes is shown full size, and
cropped, from a copy held in memory and never sent (up to 4,096 px by default), so a picture they edit is
encoded from the photo's own detail. The full-size view of a photo with a copy can show more
detail than an unedited photo is sent with; where no copy could be made, the photo is shown as it
will be sent. The thumbnail is always what is sent.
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

## Pictures: the `health` and `location` purposes, the block, and the switch

Every part of a bundle has a purpose, resolved with
`PharenBundlePartKind.consentPurpose(trigger:)`: network traces and breadcrumbs use
`telemetry`; pictures use `content`. App context inherits its parent's purpose: `content`
for feedback, `telemetry` for crashes. The SDK supplies no app-context bag and
has no public setter for one. A part whose purpose is not granted is left out before its
producer is read. Pictures are the one part whose default is derived
from consent: **where the person has granted `health` or `location`, the pictures the SDK takes of
your app's screens start off** — the frame taken as the form opens, a screenshot and a screen
recording — because a frame from an app that asks for that consent is likelier to show someone
other than the sender, or where they are. A photo the person picks from their library or takes
with the camera from the form, or a video they pick, stays available: they chose it, see it before
sending and can remove it, and like every picture it is re-encoded without its location or camera
metadata. A video, picked or recorded, still needs recordings turned on. A setting's `false`, the
runtime switch and the `content` purpose turn the person's own photos and videos off as they turn
off every picture. Such an app masks first, then turns
the screen's own pictures on where a reviewer sees it:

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
case .available:              showScreenshotHint() // the frame, the screen's pictures and the person's photos are offered
case .offBySetting:           hideScreenshotHint() // attachments.enabled false (compiled or served), diagnostics off, a count of zero, the kill switch, or report withholding — no picture
case .offByConsent:           hideScreenshotHint() // pictures may not leave under content — no picture
case .offByRuntimeSetting:    hideScreenshotHint() // setAttachmentsEnabled(false) on this install — no picture
case .offByDefaultForHealth:  hideScreenshotHint() // health granted, no choice made — the person's photos only, unless switched off at runtime; mask, then turn on
case .offByDefaultForLocation: hideScreenshotHint() // location granted, no choice made — the person's photos only, unless switched off at runtime; mask, then turn on
case nil:                     hideScreenshotHint() // the SDK is off
@unknown default:             hideScreenshotHint() // a reason a later SDK adds: offer nothing it cannot name
}
```

When several reasons hold, the one named is the one to change first. The report sheet reads
the same answer for its frame, its screenshot and its recording, and the report records the same
reason for a screen picture it leaves out. `carries(.attachment)` answers whether any picture may
ride, so under the `health` and `location` default it is `true`: the person's own photos may,
unless `setAttachmentsEnabled(false)` holds, which `attachmentAvailability` names only after the
default. `isCollecting`
reports whether diagnostics collection is on, before report withholding and individual part
consent. `carries` and picture
availability also check whether a report is currently allowed.
