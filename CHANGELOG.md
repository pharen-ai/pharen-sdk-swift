# Changelog

## 2.6.1 — 2026-12-27

- **Fixes.**
  - Request details mask credential values in more places.
  - A report marks its request details `truncated` when it leaves out older requests to fit.
  - A `subcategory` passed with a report of kind `.other` is left out, and the SDK logs a warning.
    See [Feedback](Guides/Feedback.md).
  - Some request details take less processing time.
  - Request details that have expired leave the report preview. The person can still send the
    report.
  - When there is no room to store a report's request details, the report is sent without them.
  - On iOS 27.3, the report form opens without a system image error in the console.
  - The first picture in a report after a fresh install is saved without a system file error in the
    console. On wide-color devices, pictures keep vivid colors more accurately.
  - The privacy guide lists more of what diagnostics can collect, for your App Privacy answers. See
    [Privacy](Guides/Privacy.md).

## 2.6.0 — 2026-12-19

- **Declared fields on the contextual report.** Pass `fields` to
  `presentFeedbackReport` to send named values your app already holds. The form previews each
  field under its label when available, or under its key. See
  [Feedback](Guides/Feedback.md#send-declared-fields-with-a-report).
- **Feedback close callbacks.** Pass `onClose` to `presentFeedbackSheet` or
  `presentFeedbackReport` to update your app when the SDK or a system gesture closes the sheet.
  The outcome tells you whether the device accepted the report for delivery, the person canceled,
  or the sheet was dismissed. See [Feedback](Guides/Feedback.md).
- **Request details capture JSON and form bodies.** Reports keep the request, its status and
  captured headers when the SDK leaves out another format or a body it cannot read whole.
  The report explains the omission, and your redaction closure receives only captured bodies. See
  [Field diagnostics](Guides/Field-Diagnostics.md).
- **Mask identifiers in URL paths.** Set `diagnostics.network.pathMasks` to hide your app’s
  identifiers from captured URL paths while keeping the rest of the route readable. See
  [Configuration](Guides/Configuration.md#mask-app-specific-url-path-segments).
- **Limits on nested event data.** `track` refuses events whose properties exceed the nesting
  limit. The SDK leaves out an over-limit breadcrumb and keeps the rest of the error report.
  See [Analytics and identity](Guides/Analytics-and-Identity.md) and
  [Crashes and errors](Guides/Crashes-and-Errors.md).
- **Fixes.**
  - Request details mask credential values in more places.
  - JSON request details keep decimals such as `19.99` without adding spurious digits.

## 2.5.0 — 2026-12-15

- **Take photo on the report form.** Set `diagnostics.attachments.camera.enabled = true` and
  declare `NSCameraUsageDescription` to let a person take a photo from the report form. See
  [Feedback](Guides/Feedback.md).
- **Sharper photos.** Photos on a report can keep more detail, so small text in them is easier to
  read. See [Feedback](Guides/Feedback.md).
- **Crop, and picture editing without dragging.** A person can crop a picture before sending it,
  and can crop, pixelate or mark part of one with buttons as well as by dragging, including with
  VoiceOver. See [Feedback](Guides/Feedback.md).
- **Reports over the size limit.** When a report from the form is too large, the oldest request
  details and log lines are left out to make room, and the report records what was cut. If its
  pictures still do not fit, the report is not sent and the form asks the person to remove some.
  The form also tells the person when there is no room for another picture. See
  [Feedback](Guides/Feedback.md).
- **Photos and videos under `health` and `location`.** While either is granted, a person can now
  add their own photos, and videos where recordings are on.
  `diagnostics.attachments.enabled = false` and `setAttachmentsEnabled(false)` turn every picture
  off. Pictures the SDK takes of your app's screens stay off by default, and
  `diagnostics.attachmentAvailability` still answers `.offByDefaultForHealth` or
  `.offByDefaultForLocation` for them. See [Field diagnostics](Guides/Field-Diagnostics.md).
- **Steps under `health` and `location`.** If your build records steps, a report carries them
  without on-screen text while either is granted, rather than leaving them out. See
  [Feedback](Guides/Feedback.md).
- **A subcategory on the contextual report.**
  `presentFeedbackReport(category:subcategory:context:)` labels a report your app opens with your
  own id for it: a lowercase letter, then up to 31 lowercase letters, digits or underscores. An id
  that does not match is left off the report. See [Feedback](Guides/Feedback.md).
- **Cached responses in the network trace.** A request answered from the device's own HTTP cache is
  marked `from_device_cache`.
- **Crash test in the developer panel.** On debug and ad-hoc builds, the developer panel offers
  **Crash the app**, which closes the app with a test crash once you confirm, so you can check that
  crash reports reach you. The crash is reported the next time the app opens, as any crash is. See
  [Crashes and errors](Guides/Crashes-and-Errors.md).
- **API changes.** `PharenFeedbackCollecting` gains `presentReport(category:subcategory:context:)`,
  so a type of your own that conforms to it needs the method.

## 2.4.0 — 2026-12-15

- **Request details in reports.** For the hosts and paths your build lists in
  `diagnostics.network.detail.routes`, a report can carry a failed request's headers and bodies,
  which the person can read on the report form and remove before sending. Nothing is kept by
  default, and while the person has granted `health` or `location` request details stay off unless
  your build sets `detail.enabled = true`. `Authorization` is not kept, values under common
  credential names or that look like a credential are replaced, and your own redaction runs last.
  The SDK observes requests to the listed routes on its own, without loading them again. See
  [Field diagnostics](Guides/Field-Diagnostics.md).
- **Automatic network observation.** With `diagnostics.network.automatic.enabled` on, the network
  trace records the requests your app's in-process sessions make, without routing each session to
  the SDK. While the SDK observes a request, its task's `delegate` reads as the SDK's observer, and
  every delegate call still reaches your delegate. See
  [Field diagnostics](Guides/Field-Diagnostics.md).
- **Picker options.** Your feedback policy can choose which kinds of report the picker offers, and
  can hide its Developer row; with one kind left and no Developer row, the sheet opens that kind's
  form directly. To keep a kind or the Developer row hidden from the first launch, leave the kind
  out of `config.feedback.categories` or set `config.feedback.developerPanel.enabled = false`; the
  policy can narrow either but does not add back what your build left out. See
  [Feedback](Guides/Feedback.md).
- **SwiftUI in steps.** Steps now record taps in SwiftUI, and SwiftUI screens your app does not
  name. Name a view with `pharenStepName(_:)` and a screen with `pharenScreen(_:)` so their steps
  carry those names; a tap on a view your app does not name records only that the person tapped,
  and on which screen. See [Feedback](Guides/Feedback.md).
- **`location` consent purpose.** Grant `location` while your app collects or shows a person's
  location. Like `health`, it is a runtime opt-in only, and while it is granted a report carries
  neither your app's log nor the steps, and pictures start off. See [Privacy](Guides/Privacy.md).
- **Product settings in `sdk.config_applied`.** When the configuration your app receives includes
  settings shared across its product, `sdk.config_applied` carries `product_config_version` and
  `product_id`, and a change to those settings is reported as a newly applied configuration.
- **Extensions, widgets and App Clips.** Envelopes now say what kind of binary sent them, as
  `build.binary_kind`, so a widget, another app extension or an App Clip that runs the SDK under
  its own bundle identifier can be told apart from your app. See [Delivery](Guides/Delivery.md).
- **Compiled diagnostics switches hold.** A build that sets `diagnostics.enabled` or
  `diagnostics.crashTrace.enabled` to `false` keeps that part off: a served `true` no longer turns
  bundles or crash traces on, as with the network trace and attachments. Quick Help on
  `PharenDiagnosticsSettings` names the settings a served configuration can change, and which only
  narrow. See [Configuration](Guides/Configuration.md#turn-each-part-on-or-off).
- **API changes.** `PharenBundlePartKind` gains `networkDetail`, `PharenConsentPurpose` gains
  `location`, and `PharenAttachmentAvailability` gains `offByDefaultForLocation`, so a switch over
  any of them meets a new case.
- **Fixes.**
  - A screen's title in steps is taken back when a view masked in SwiftUI appears after the screen
    did, or when your app marks the screen's own view after it appears, and a SwiftUI screen's
    title is withheld when your app marks with `pharenPrivacyMask` the view of a view controller
    the screen embeds.
  - Key presses and suggestions on the on-screen keyboard, and taps on what your app shows with
    the keyboard, such as an input accessory view, are no longer recorded as taps in steps.
  - `consent.denied_drop` is no longer reported for a purpose withdrawn through `revoke(_:)` or
    `setConsent(granted:)` on this release or later; a purpose your app has not granted is still
    reported.
  - A path segment that holds a `;` parameter, such as `cart;jsessionid=…`, is recorded in the
    network trace as `{id}`.
  - Under an evaluation key, a report's diagnostics wait on the device once your evaluation stops
    collecting that kind of report.
  - A log line that holds a headers dictionary, such as one written with
    `"\(response.allHeaderFields)"`, now has a `Set-Cookie` or other credential value replaced
    with `[redacted]`.
  - A handled error's message from `recordError` now has values that look like a credential, a
    card number or an email address replaced, as log lines do, and a very long message is cut
    short.
  - `sessions_since_failure` and `failed_before` on `session.start` no longer count a crash or a
    foreground death whose report the person's consent kept from being sent; the rating prompt
    still counts every one. An install that had already failed before updating sends neither
    until its next reported failure.
  - A hang reported after your app updates no longer marks frames in the earlier build of your
    app's own code as not yours, where your app still ships that code under the same name; those
    frames carry no in-app mark. Frames in a Swift runtime library your app bundles are now marked
    as not yours, as other system libraries are.

## 2.3.0 — 2026-12-11

- **Banners and sheets for app notices.** Notices can appear as a banner or a sheet as well as a
  full-screen cover, so maintenance, update-available and the new what's-new notices now show.
  People can close a banner or sheet, reported as `app.notice_dismissed`, and a sheet counts
  against your prompt budget. See [App notices](Guides/App-Notices.md).
- **Notices in debug builds.** Debug builds now draw notices as an App Store build does, with a
  debug-only Dismiss on each cover and console changes arriving without a relaunch. The developer
  panel previews each notice and says why one is not shown.
- **Memory and debugger at exit.** `app.exit` adds `memory_footprint_bytes`,
  `memory_available_bytes` and `debugger_attached`, to help tell a memory kill or a debugger stop
  from other exits. See [Crashes and errors](Guides/Crashes-and-Errors.md).
- **Device details in reports.** A report started from the SDK's form carries the screen the app
  last named, as `screen` on `feedback.report`. It also carries device details, on by default and
  turned off with `diagnostics.deviceProfile.enabled`: the form shows the person's own figures,
  such as free storage, heat and the battery where the app has turned battery monitoring on, counts
  the app's memory and processor readings without showing them, and lets the person remove them
  from the report.
- **App log in reports.** With `diagnostics.logs` on, `Pharen.log(_:level:subsystem:category:)`
  writes a line a report can carry, and `diagnostics.logs.systemLog`, also off by default, adds the
  app's own entries from the system log. The form names the log and counts its lines, and the
  person can remove it but not open it.
- **Steps in reports.** With `diagnostics.steps` on, a report can carry the screens and taps that
  led to it (screens and taps in UIKit, and in SwiftUI the screens your app names with
  `Pharen.screen`), and `diagnostics.steps.onScreenText` adds screen titles and the labels of
  tapped controls. Both are off until your build turns them on, and, like the log, steps are
  named, counted and removable on the form but do not open, and are not kept while the person has
  granted `health`. Before a log line's message or a step is kept, the SDK replaces what looks
  like a credential, a card number or an email address with `[redacted]`; this catches common
  shapes, not every one. See [Feedback](Guides/Feedback.md).
- **App Privacy.** The SDK's privacy manifest adds Other Diagnostic Data, for the app log, and App
  Functionality as a purpose of Product Interaction, for steps, both linked and not used for
  tracking, and a disk-space reason for the free-storage figure. Device details are Performance
  Data, which the manifest already declares, and are on by default. Review your App Privacy answers
  against Xcode's privacy report, and cover the log and steps in your privacy notice if you turn
  them on (see [Privacy](Guides/Privacy.md)).
- **Evaluation keys.** A development build logs a warning when its evaluation key is not served,
  with the next step.
- **Consent and sign-out.** Capturing fatal crashes, network diagnostics and breadcrumbs requires
  `telemetry`, and withdrawing it clears them. `reset()` and withdrawing a purpose now also apply
  to work still on its way to being sent, and can close an open report, rating card or survey
  without sending it (see [Privacy](Guides/Privacy.md)).
- **API changes.** `PharenBundlePartKind` gains `deviceProfile`, `logs` and `steps`,
  `PharenDiagnosticsSettings` gains `deviceProfile`, `logs` and `steps`, and
  `attachmentAvailability` can report `offByDefaultForHealth` where it reported
  `offByRuntimeSetting`. `PharenBundlePartKind.consentPurpose` is deprecated; use
  `consentPurpose(trigger:)`.
- **Less in each diagnostic.** Network paths are redacted more thoroughly, and the preferred
  language is recorded with less detail.
- **Fixes.**
  - An unusable configuration no longer replaces the last good one.
  - An evaluation key works with longer app ids.
  - When an evaluation key's policy check is answered as unauthorized, the SDK keeps what is
    waiting and tries again later.
  - A rating card or survey is counted as shown only once it appears.
  - A rating card no longer closes the app's own sheets as it goes away.

## 2.2.0 — 2026-11-20

- **Console output.** SDK lines start with `[Pharen]` and their level. Set how much the SDK writes
  with `config.logLevel` or the `PharenLogLevel` Info.plist key. See
  [Console output](Guides/Configuration.md#console-output).
- **Push in a SwiftUI app.** The sample's `PushAppDelegate.swift` is an app delegate for push,
  ready to copy. See [Push](Guides/Push.md#in-a-swiftui-app).
- **Feedback attachments.** People can preview an attachment, mark it up or pixelate part of it,
  and take a screenshot. Set `config.diagnostics.attachments.screenRecording.enabled = true` to
  allow short screen recordings or videos from Photos. In-app recordings show the person's touches
  and respect your privacy masks; a video picked from Photos is not masked.
- **Evaluation builds.** Under an evaluation key, the SDK sends only the events your evaluation
  collects. Rating prompts appear as configured, and surveys when your evaluation collects survey
  answers.
- **The report form.** The context your app passes to `presentReport(category:context:)` is shown
  with the attachments, as part of what is sent.
- **Secondary text.** Captions and notes on the SDK's forms, prompts and notices have stronger
  contrast.

## 2.1.0 — 2026-11-10

- **Private evaluation builds.** When evaluation is enabled for your organization, use an
  evaluation key to try Pharen in a private Debug build. To verify your integration, send a text
  report and find it in Feedback.
- **Feedback and surveys.** The forms acknowledge submission on the device; delivery shows in the
  console. If a selected image cannot be prepared, the report form keeps the draft so the person
  can retry or remove it.
- **Crash and session recovery.** A crash report carries its session's context when the SDK can
  match it to the same install and session.

## 2.0.0 — 2026-10-23

The first Swift Package Manager release of PharenSDK.

### Compatibility

- **Stable API for 2.x.** The public API follows Semantic Versioning: `from: "2.0.0"` resolves
  every 2.x release, and a breaking change comes only with a new major version. A later 2.x
  release can require a newer Xcode; the README states the floor. Support windows are in the
  [SDK support policy](https://www.pharen.ai/docs/sdk-support).
- **Platforms.** iOS 15 and later, on device and in the Simulator (arm64 and x86_64), plus a
  macOS 13 slice for test targets. Requires Xcode 26.0.1 or later (Swift 6.2). The public API is
  `Sendable`, so it works in the Swift 6 language mode.
- **Install.** Swift Package Manager only, with no third-party dependencies. The package resolves
  one compiled, codesigned XCFramework from this repository's Releases, pinned by its checksum.
  See the README's [Install](README.md#install-spm) section.

### What the SDK does

- **Consent at the boundary.** Every event belongs to a consent purpose (`telemetry`,
  `behavioral`, `identity` or `content`; `health` is reserved for special-category data). An
  event whose purpose is not granted is not stored or sent, and withdrawing a purpose clears what
  is queued under it.
- **Crashes, hangs and errors.** Fatal crashes, system-diagnosed hangs, exits no crash report
  describes, and handled errors with breadcrumbs. Your app's frames are symbolicated from the
  dSYMs you upload.
- **Sessions and analytics.** Automatic sessions, `track`, `screen`, `identify` and `reset`.
  Identity traits go to a restricted store, separate from the event stream.
- **Performance.** App start, screen render, network timing and thermal state.
- **Feedback.** A reporting sheet that opens on a shake or from your own button, NPS and CSAT
  forms, contextual reports, an optional reporter address, and screenshots that respect your
  privacy masks.
- **Ratings.** The system rating prompt and a rating question, shown under a policy you serve.
- **Deep links and push.** Inbound universal links, confirmed by the platform before routing, and
  push token registration.
- **Remote configuration.** Flags, a remote stop for the SDK, and app notices: update required,
  retired, outage, kill switch and waiting room.
- **Field diagnostics.** Recent network requests and app context attached to reports and
  crashes, under limits you control.
- **Storage and monetization.** The app's storage footprint, cleanup and storage-pressure
  signals, and the paywall, purchase and usage-limit funnel.
- **Delivery.** A durable, size-limited offline queue with batching and retries.
- **Localization and accessibility.** The SDK's own screens are localized and support Dynamic
  Type, VoiceOver, Reduce Motion and dark mode.

The [README](README.md) is the overview, each capability has its own guide in
[`Guides/`](Guides), and [AGENTS.md](AGENTS.md) is the condensed guide for coding agents.
