# Consent and privacy

Part of the [PharenSDK guides](../README.md#guides).

## Consent

Consent is enforced at the boundary: every event is checked against its purpose before it is
queued, and an event whose purpose is not granted is dropped there. Purposes and what they
gate:

| Purpose | Gates |
|---|---|
| `telemetry` | `app.crash`, `app.error`, `app.exit`, `app.launch`, `app.notice_shown`, `app.notice_dismissed`, `app.notice_action`, `perf.*`, `storage.*`, `cleanup.scan_completed`, and the SDK's own reports: `sdk.error`, `sdk.config_snapshot`, `sdk.config_applied` |
| `behavioral` | `session.*`, `user.screen`, `user.event`, `deeplink.opened`, `install.referred`, `push.*`, `rating.*`, `feedback.survey_shown`, `feedback.survey_dismissed`, `feedback.survey_refused`, `monetization.*`, `cleanup.marked`, `cleanup.freed` |
| `identity` | `identity.identify`, `identity.alias` (and the identity-store send behind `identify`) |
| `content` | `feedback.nps`, `feedback.csat`, `feedback.report` |
| `health` | Special-category data — **reserved**: no API writes the special-category store. A grant changes what the SDK collects: the pictures it takes of your app's screens start off — a default the app overrides once it has masked its screens, while a photo the person picks or takes from the report form, or a video they pick where recordings are on, stays available; see [Field diagnostics](Field-Diagnostics.md) — and while the grant stands a report carries none of your app's log, and its steps carry no on-screen text; see [Feedback](Feedback.md). Runtime opt-in only — dropped at start from the plist and from `start(granting:)` alike. Keep it out of any "grant all" action your banner offers: a runtime `setConsent(granted:)` stores the set it is given. |
| `location` | Precise location — **reserved**: this SDK collects no location. Grant it while your app collects or shows a person's location, and withdraw it when your app no longer does. A grant changes what the SDK collects as `health` does: the pictures the SDK takes of your app's screens start off while a photo the person picks or takes from the report form, or a video they pick where recordings are on, stays available, and while the grant stands a report carries none of your app's log, and its steps carry no on-screen text; see [Feedback](Feedback.md). Runtime opt-in only, and kept out of any "grant all" action, as `health` is. |

Two restricted stores stand behind these purposes, and neither is the event stream: the
**identity store**, which `identify()` writes under `identity`, and the **special-category
store**, which `health` gates and which nothing writes. They are separate
tables with separate keys, and `identify()` reaches only the first — which is why a
special-category value has no place in a trait: the identity store treats everything it holds
as a trait, and only the special-category store gives a value special-category handling.

```swift
guard let consent = Pharen.shared?.consent else { return }   // nil until start, or with no key
consent.setConsent(granted: [.telemetry, .behavioral, .identity])  // e.g. from your consent banner
consent.grant(.content)
consent.revoke(.behavioral)
consent.granted   // Set<PharenConsentPurpose>
```

Withdrawing a purpose stops new collection for it and removes waiting events for that
purpose. Withdrawing telemetry also removes waiting crash reports. A later grant cannot
revive work that was waiting to enter the queue under the old grant. Requests already
handed to transport can finish.

If protected storage prevents cleanup, the SDK remembers the unfinished withdrawal.
It retries at startup and before accepting a new grant for that purpose. Check
`consent.granted` after granting. If the purpose is still absent, retry the grant when
storage is accessible. Other purposes can remain available. Recovery across launches
depends on the system accepting the saved decision. The SDK logs a storage error if
preferences cannot confirm it. Reapply your own consent choices after a storage failure.

On the first upgrade from an SDK without cleanup records, the SDK checks stored data
against the saved grants. An anonymous report address can stay when content is still
granted. While identity cleanup is pending, the built-in form hides optional contact
fields and waits to offer a form that requires an address. Reopen a form after changing
users or withdrawing permission.

## Privacy

- **Consent-gated at the boundary.** Every event carries an explicit consent context, present even when empty; an event is enqueued only if its purpose is granted, and an event without a consent context is rejected at ingest.
- **No PII in event properties.** Identity traits (email/name/phone) flow through `identify()` to the identity store, a restricted store separate from the event stream, and are not inlined into the stream or logs.
- **Log lines and steps are scrubbed.** Before a line's message from `Pharen.log` or the platform's log, or a step, is kept for a report, the SDK replaces what looks like a credential (a password or token value, an authorization header, a JSON Web Token, a password in a URL), a card number or an email address with `[redacted]`. It catches common shapes, not every one, so keep such values out of what your app logs, including subsystem and category names, and out of screen names and accessibility identifiers.
- **Request details keep no credential.** Where your app lists routes for request details, `Authorization` and `Proxy-Authorization` are never kept, a value whose header name, JSON key or form field names a credential is replaced with `[redacted]`, and your own redaction runs last. Details wait in memory only and ride only a report the person sent after reading them on the form. See [Field diagnostics](Field-Diagnostics.md#request-details-headers-and-bodies-for-the-routes-you-name).
- **`org_id` is server-stamped** — the SDK does not send it.
- **Light on the app:** writing and sending run off the calling thread, in batches. The measured footprint is published at https://www.pharen.ai/sdk.

## Privacy manifest (PrivacyInfo.xcprivacy)

The SDK ships its own Apple privacy manifest, declaring what it does:

- **Collected data** (*no* tracking), every type declared *linked*: Device ID (the SDK's own random per-install anonymous id), Product Interaction (analytics, and app functionality for the screens and taps a report carries where your app turned steps on), Performance/Crash data (app functionality and analytics), and **Other Diagnostic Data** (app functionality: the lines your app writes with `Pharen.log` and its own system-log entries, which a report carries where your app turned the log on; the breadcrumbs your app leaves, which crash reports, handled errors and reports carry; the recent requests a crash report or a report carries, as host, path pattern, method, status, sizes and timing; and, for the routes your app lists, the headers and bodies of requests and of their responses that a report carries); **User ID**, the id your app passes to `identify()` (app functionality and analytics); and, for the feedback surfaces (app functionality, user-initiated), **Other User Content** (the free text a person writes into NPS/CSAT/bug reports and the screen frame a report captures with their say-so), **Photos** they pick from their library or take with the camera from the form to attach, and the **Email Address** the report form asks for, so the report's author can be reached.
- **Required-reason APIs**: UserDefaults (`CA92.1` — the SDK's own suite in the app container), SystemBootTime (`35F9.1` — the time budget the storage footprint walk holds itself to; an elapsed-time measure, not sent), FileTimestamp (`C617.1` — the container creation date shown as "Installed" in the dev build panel, display-only; and the app's own executable's change time and added date, from which only `binary_reinstalled_with_data`'s yes-or-no is sent), DiskSpace (`7D9E.1` — the device's free storage, read when a person starts a report, shown to them in the report form, where they can remove it, and sent only inside a report they send).

The manifest ships inside the framework, where Xcode's privacy report reads it; the report is the reference for your App Privacy answers, which are yours to keep accurate. Everything is declared *linked*: Apple counts collected data as linked when it is tied to the user "via their account, device, or other details", unless privacy protections are applied before collection, and every event and report the SDK sends carries the install id, a device-level id that persists for the life of the install. Calling `identify()` adds your user id to all of it, and the report form's contact field, visible by default, stores a report's address beside the install id. Declaring it linked is the safe side, and an app can answer as the report shows.

Two things depend on what your app puts in them, so check them against your own answers. Headers, bodies, breadcrumbs and log lines can hold data of another type. And when your app opens a link on one of its link hosts, the SDK sends the link's host, path and query to Pharen to resolve it, whatever consent is granted ([Deep links](Deep-Links.md)).

Two narrower answers are your app's judgment, made against Apple's own criteria rather than on the SDK's word:

- **Not linked.** An app that never calls `identify()`, sets `feedback.contact.mode` to `.hidden`, and passes `identifyDevice` no id its own systems can join to a signed-in user sends the install id and nothing that names anyone. Whether that is "not linked" under Apple's definition is for you to decide; the install id still rides everything. If you answer not linked, User ID and Email Address are not collected and can be left out.
- **Optional disclosure.** Apple lets an app leave out data that meets all of its criteria: not used for tracking, advertising, marketing or other purposes; collected only infrequently, outside the app's primary function, and optional for the user; and provided by the user in the app's interface, clear to them, with their name or account name prominently displayed in the submission form, and chosen by them each time. The SDK's report form does not display a signed-in account, so it does not meet the last criterion, and feedback reaches the platform only through that form. It does not cover what the SDK attaches on its own, such as diagnostics.

A manifest cannot remove the SDK's entries, so either answer is made in App Store Connect. Pass `identify()` an opaque user id rather than an email address or phone number: either works, and the platform replaces it with a reference of its own before storing any event, but it is personal data sent with every event; a development build logs a warning when an id looks like one.

## What Pharen does not do

- **No chat UI.** Pharen does not build generic messaging. The transport legs are:
  - System → user: **Push** (APNs)
  - User → system: **Feedback** (the SDK's reporting sheet: `presentSheet` / `presentReport`)
- **No PII in the event stream.** Identity traits and device attributes route to the identity store — a restricted store of its own — via `identify()` / `identifyDevice()`, not through `properties`.


### Crash capture and a later opt-in

Without telemetry permission, fatal handlers retain only a local failure marker bound to its credential/environment pair, with no crash payload. The marker is not sent. Starting a new telemetry permission interval discards pending crash files rather than sending an earlier declined interval's reports. App-owned performance accumulators must also start a fresh interval when permission changes.

A runtime usage-consent grant also bounds session summaries: a session begun before the current permission interval produces no end summary, including after relaunch. Later fully consented sessions continue to report normally. This favors omission over reporting a duration that includes declined activity.
