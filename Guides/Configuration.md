# Configuration

Part of the [PharenSDK guides](../README.md#guides).

## The Info.plist keys

`Pharen.start()` and its `granting:` / `configure:` forms read these keys from the app's
Info.plist:

| Key | Required | Value |
|---|---|---|
| `PharenIngestKey` | yes | The ingest key (`YOUR-INGEST-KEY`), one per app and environment — see [Keys](https://www.pharen.ai/docs/api-keys). Public by design — commit it. **Empty or missing ⇒ the SDK stays fully off**: `start` returns `nil` and installs nothing. That is the recommended way to disable Pharen in local or unconfigured builds. A development build says so in one warning line; any other build stays silent. |
| `PharenConsentGrantedAtBuild` | no | Array of purpose strings granted at launch (`telemetry`, `behavioral`, `identity`, `content`). `health` or `location` listed here is dropped at start, logged and reported: each is a runtime opt-in, not a build-time grant. A value passed to `Pharen.start(granting:)` **replaces** this array — pick one form. |
| `PharenIngestBaseURL` | no | For an ingest you run locally while developing: read only in a development build (a simulator build, or one signed for development). A release build ignores it, logs that it did, and sends to the SDK's own host. Must be `https`, or `http` to a loopback host only; anything else turns the SDK off rather than downgrade transport security. |
| `PharenLinkDomains` | no | Array of extra universal-link domains the deep-links module accepts inbound (`["myapp.example"]`), beyond the hosts the platform serves for your app. `pharen.link` is accepted until the platform has named your hosts, so a first launch still opens its links. Each entry still needs its `applinks:` associated-domain entitlement. |
| `PharenFeedbackContact` | no | `optional` (the default), `required` or `hidden` — whether the report form asks the person for a way to reach them; see [The reporter's address](Feedback.md#the-reporters-address). |
| `PharenAppEnvironment` | no | The test environment this build sends to, by name, when its ingest key is a test key — see `appEnvironment` below. Typically `$(PHAREN_APP_ENVIRONMENT)`, set per build configuration. Empty, only whitespace, or missing ⇒ none declared, and the key's own environment applies; so is a value that is not printable ASCII of at most 64 characters, which is logged at start. |
| `PharenLogLevel` | no | How much the SDK writes to the console: `off`, `error`, `warning`, `info` or `debug` — see `logLevel` below and [Console output](#console-output). |

`CFBundleShortVersionString` and `CFBundleVersion` supply the app version and build.

Grant consent in code with `Pharen.start(granting:)` — it is a policy decision about what you
collect, and it should read like one, in a line a code reviewer sees. Prefer configuration?
Declare the purposes in `PharenConsentGrantedAtBuild` and call `Pharen.start()`; the two forms do the
same thing, and when both are present the code value wins.

## The start forms

| Call | Configuration | Consent |
|---|---|---|
| `Pharen.start(granting:) { config in … }` | Info.plist, then the block over the parsed `PharenConfig` (the block is optional) | The purposes you pass (replaces `PharenConsentGrantedAtBuild`) |
| `Pharen.start() { config in … }` | Info.plist, then the block (optional) | `PharenConsentGrantedAtBuild`, or whatever the block writes to `consentGrantedAtBuild` |
| `Pharen.start(config:)` | A `PharenConfig` you built | `config.consentGrantedAtBuild` |

The Info.plist forms return `nil` when unconfigured. `start(config:)` always returns an
instance; with an empty `ingestKey` it logs a warning and returns a stub that refuses every
event, installs no handlers and writes nothing to disk. One instance per process: a second
`start` logs loudly and returns the existing instance with the new configuration ignored.
`Pharen.shared` is that instance (`nil` before start) — read it at each call site rather than
caching it in your own singleton. A start the system makes before the device's first unlock since a
restart (a silent push or a fetch, say) cannot read what the SDK keeps on the device, so until the
unlock `shared` is an instance that collects nothing, and at the unlock it becomes the started one.

The other decisions a reviewer should see go in the block that follows the line, on the
configuration parsed from Info.plist. What the block sets wins; what it does not set keeps
the plist's answer or the default.

```swift
Pharen.start(granting: [.telemetry, .behavioral]) { config in
    config.ratings.minCheckpoints = 5                 // thresholds only — the switch is the policy you write in the console
    config.diagnostics.attachments.enabled = true     // pictures with a report, once your screens are masked
    config.shake.enabled = false                      // you will call presentFeedbackSheet() yourself
    config.feedback.contact.mode = .hidden            // the report form does not ask for an address
}
```

The block does not set the key, the release identity or the app: they come from Info.plist,
the bundle and the ingest key. `health` and `location` cannot be granted at start by any form —
a value written into `consentGrantedAtBuild`, on the granting line, in a plist or in the block, is
dropped at start, logged as a warning and reported as `config.health_at_build` or
`config.location_at_build` (an `sdk.error`, which rides the `telemetry` purpose). A
`feedback.categories` naming none of the picker's three kinds is refused the same way, reported as
`config.feedback_categories_refused`, and all three apply.

## Configuring in code

`start(config:)` skips Info.plist: a host that assembles its own configuration — a test
harness, a hosted seam, a migration — builds the `PharenConfig` and starts with it.

```swift
import PharenSDK

// The ingest endpoint is compiled in, the app is derived from the key, and the version and
// build are read from the bundle — none of them is an integration step, and none can be
// typed against.
let pharen = Pharen.start(config: PharenConfig(
    ingestKey: "YOUR-INGEST-KEY",   // public by design; safe to commit
    consentGrantedAtBuild: [.telemetry, .behavioral, .identity]
))

pharen.track("checkout_completed", properties: ["order_value": 49.99, "items": 3])
pharen.screen("Cart")
pharen.identify("cus_482", traits: ["plan": "pro"])  // needs .identity; traits → the identity store, not the event stream
pharen.crashReporting.recordError("payment failed")
```

Every call is gated by a purpose (the table under [Consent](Privacy.md#consent)): `track` and `screen`
by `behavioral`, `identify` by `identity`, `recordError` by `telemetry`. A call whose purpose
is not granted is dropped quietly — that is the privacy design — so grant what you call.

`PharenConfig` reads `appVersion` and `appBuild` from the bundle (`CFBundleShortVersionString` /
`CFBundleVersion`), the same values your release registers, and the server derives the app
from the ingest key, which is minted for one app. Neither is settable, and the configuration has
no field for the app. Pass `bundle:` to read another bundle.

## `PharenConfig` reference

Every field, with its default. The Info.plist forms set `ingestKey`,
`consentGrantedAtBuild`, `linkDomains` and `feedback.contact.mode`; everything else is
code-only. Where the SDK sends is not a field: every release build sends to the SDK's own host
over HTTPS, and a request or redirect to plain HTTP anywhere but the device itself is refused. A field remote config can also serve is spelled the way the served document spells
it, in Swift's casing — `shake.enabled`, `feedback.contact.mode`, `feedback.categories`,
`feedback.developerPanel.enabled` (served as `feedback.developer_panel.enabled`), `ratings`, the
parts of `diagnostics` — so a knob reads the same in this block, in a served document and in the
build's config report; a number that would be ambiguous carries its unit in its name.
`appVersion` and `appBuild` are read from the bundle on every path, and the app is derived by
the server from the ingest key — the configuration has no field for it.

| Field | Default | What it does |
|---|---|---|
| `ingestKey` | — (required) | Sent as `X-Pharen-Ingest-Key`. The server derives organization, app and environment from it. The SDK does not send the organization or the app; it may declare a test environment (`appEnvironment`) but does not stamp one — the server decides. Empty ⇒ the SDK is off. |
| `appEnvironment` | `nil` (or `PharenAppEnvironment`) | The test environment this build sends to, by name — `qa`, say, where the key's own environment is `staging`. Sent with every request as `X-Pharen-App-Environment`; `nil`, empty or only whitespace sends nothing. A value set in the start block replaces the plist's. Only a test key reads it, and one minted pinned to its environment ignores it; a live key always sends to your live environment. The name is trimmed and sent only when it is printable ASCII of at most 64 characters; anything else is logged at start and declares nothing. A name the platform cannot use — misspelled, archived, not one of yours — is not refused, and the data goes to the key's own environment. Read at the first `start` in a process, so an in-app environment chooser's choice takes effect at the next launch. |
| `appVersion` / `appBuild` | from the bundle | The release identity every event carries (`CFBundleShortVersionString` / `CFBundleVersion`). Read-only, so crashes and symbols match the release you registered. |
| `maxQueueDepth` | `15_000` | Events held offline — the queue's share of what the SDK keeps on the device for sending, which is 30 MB and 15 000 items across the queue, crash reports and identity updates together. Past either bound, the oldest events your own calls recorded go first; see [Delivery](Delivery.md). |
| `crashReporting` | `.default` | `crashReporting.enabled` (`true`): install the crash and error handlers at start, and upload any pending report. `crashReporting.startupCrashSendTimeoutSeconds` (`2`): how long `start` waits for a crash the previous run suffered *during startup* to reach the server before your app goes on, so an app that crashes at every launch can still report it. Spent on that launch alone, and only when such a report is waiting; `0` does not wait. |
| `sdkKillSwitch` | `false` | The SDK's emergency stop, compiled in: the SDK captures nothing and sends nothing but its configuration fetch; [app notices](App-Notices.md) you publish are still shown. The platform can also stop the SDK remotely. |
| `consentGrantedAtBuild` | `[]` | Purposes granted at start, before the crash handlers install. A first-run baseline: a person's later runtime choice persists across launches and is not overwritten by it; a baseline that changes between app versions is reconciled at start. |
| `linkDomains` | `[]` | Extra inbound universal-link domains, beyond the hosts the platform serves for your app. |
| `ratings` | `PharenRatingSettings()` | Compiled rating thresholds, inherited by the `ratings` policy you write in the console. No compiled switch: no prompt is presented from compiled rules alone (see [Ratings](Ratings.md)). Every part of the block is written the same way as `shake` and `diagnostics`. |
| `shake` | `.default` | `shake.enabled` (`true`): present the feedback sheet on a device shake. |
| `diagnostics` | `.default` | What a report or crash may carry, how much, and how it is delivered — nested by part (`network`, with `network.automatic` and `network.detail`, `crashTrace`, `attachments`, `upload`) and spelled the way remote config's `diagnostics` section is. `attachments.enabled` is `nil` by default (let consent decide); the count and size ceilings are the platform's. See [Field diagnostics](Field-Diagnostics.md). Code-only. |
| `feedback` | `.default` | `feedback.contact.mode` (`.optional`): does the report form ask the person for a way to reach them? `.optional` asks and takes a blank, `.required` will not send without one, `.hidden` does not ask and collects nothing. **Taking the default means your app collects an email address** — answer App Privacy with it (the SDK's manifest declares it), or set `feedback.contact.mode` to `.hidden`. Also settable as the `PharenFeedbackContact` Info.plist key. `feedback.categories` (all three): the kinds of report the picker can offer; a policy can narrow them and never add one back. `feedback.developerPanel.enabled` (`true`): the report picker's Developer row, shown only on debug, ad hoc and in-house builds; set it `false` to keep it hidden from the first launch. |
| `identity` | `.default` | `identity.persistence` (`.acrossLaunches`): the user id passed to `identify` is kept on the device, outside the device backup, so later launches send as that person until `reset()`, a withdrawal of `identity`, or `identify` with a different id. `.processOnly` keeps it for the life of the process and deletes one an earlier configuration kept — for an app that signs in on every launch. Code-only. |
| `uiLocale` | `nil` | Pin the SDK's own end-user surfaces to one language (a BCP-47 tag). `nil` follows the reader's own language preference. |
| `storageAppGroupIdentifier` | `nil` | An app-group container to include in the storage footprint. Entitlements cannot be read back at runtime, so a group container is measured only when named here. |
| `storageDirectories` | `[]` | Directories to include in the storage footprint beyond the standard containers (`PharenStorageDirectory`). |
| `logLevel` | `nil` (or `PharenLogLevel`) | How much the SDK writes to the console (`PharenLogLevel`). `nil` logs at `info` in a development build and `warning` in any other. See [Console output](#console-output). |

## Turn each part on or off

Every switch has a default. A part your build switches off stays off: a served configuration
cannot turn it on. Consent is separate from all of this: no switch grants a purpose.

The table gives the line that turns each part off, what stops, and whether a served configuration
can change the answer. **Compiled only** means no served document reaches it. **Narrows only**
means a served value can turn the part off but never on.

| Part | Turn it off | Default | What stops | Served configuration |
|---|---|---|---|---|
| The whole SDK, in a build | Leave `PharenIngestKey` empty or missing | On when a key is present | The Info.plist start forms return `nil` and install nothing | Compiled only |
| The whole SDK, as a stop | `config.sdkKillSwitch = true` | `false` | Captures nothing, and sends nothing but its configuration fetch; [app notices](App-Notices.md) you publish are still shown, and what was queued stays on the device | The platform can also stop the SDK remotely; a compiled `true` stays stopped |
| Crash and error handlers | `config.crashReporting.enabled = false` | `true` | The handlers are not installed, and a pending report is not uploaded | Compiled only: the handlers install before any document is fetched |
| Diagnostic bundles | `config.diagnostics.enabled = false` | `true` | A report or crash carries no bundle | Narrows only: a served `true` does not turn on a compiled `false` |
| Network trace | `config.diagnostics.network.enabled = false` | `true` | The recent-request window is not captured or carried | Narrows only: a compiled `false` is never turned on |
| Automatic network observation | Leave `config.diagnostics.network.automatic.enabled` at `false` | `false` | The SDK observes no session your app does not route to it, apart from requests to the routes request details list. Read only while `network.enabled` is on too | Narrows only |
| Request details in a report | Leave `config.diagnostics.network.detail.routes` empty, or set `config.diagnostics.network.detail.enabled = false` | empty, and `nil`: on for the routes listed, off where the person granted `health` or `location` | No headers or bodies are kept or offered in a report. Read only while `network.enabled` is on | Narrows only (`network.detail.enabled`, and `network.detail.everything.enabled` for a host route keeping everything); the routes are compiled only |
| Crash trace | `config.diagnostics.crashTrace.enabled = false` | `true` | A crash report carries no network tail; the handlers stay installed | Narrows only: a served `true` does not turn on a compiled `false` |
| Attachments (pictures) | `config.diagnostics.attachments.enabled = false` | `nil`: consent decides, and an install that has granted `health` or `location` starts with the pictures the SDK takes of your app's screens off; a photo the person picks or takes, or a video they pick where recordings are on, stays available | No picture is offered or sent with a report | A compiled `false` stays off: a served `true` never turns it on. Left `nil`, a served value turns it on or off; left `true`, a served `false` turns it off. A served `max_count` of `0` also turns it off, and a served count never raises the compiled one |
| Attachments, on one install | `diagnostics.setAttachmentsEnabled(false)` | — | Pictures off for that install; the choice is saved on the device | Narrows only |
| Screen recordings | Leave `config.diagnostics.attachments.screenRecording.enabled` at `false` | `false` | No recording or video from Photos is offered | Compiled only for turning it on; whatever turns pictures off also turns recordings off |
| Taking a photo on the form | Leave `config.diagnostics.attachments.camera.enabled` at `false` | `false` | **Take photo** is not offered; Choose from Photos still is | Compiled only; whatever turns pictures off also turns the camera off. Needs `NSCameraUsageDescription` in your `Info.plist` too |
| Device readings in a report | `config.diagnostics.deviceProfile.enabled = false` | `nil`: on unless the served configuration turns it off | A report carries no readings of how the device was doing | A compiled `false` stays off. Left `nil` or `true`, a served `false` turns it off |
| Your app's log lines in a report | Leave `config.diagnostics.logs.enabled` at `false` | `false` | `Pharen.log` lines are not kept or offered in a report, and the platform's log is not read | Narrows only |
| The platform's log in a report | Leave `config.diagnostics.logs.systemLog.enabled` at `false` | `false` | A report does not offer your app's entries from the platform's log. Read only while `logs.enabled` is on too | Narrows only |
| Steps in a report | Leave `config.diagnostics.steps.enabled` at `false` | `false` | No screens or taps are recorded or offered in a report | Narrows only |
| On-screen text in steps | Leave `config.diagnostics.steps.onScreenText.enabled` at `false` | `false` | Steps carry no screen titles or control labels. Read only while `steps.enabled` is on too | Narrows only |
| Shake to send feedback | `config.shake.enabled = false` | `true` | A shake presents nothing; call `presentFeedbackSheet()` yourself | Narrows only: a served `false` stops it at the next shake, and a served `true` never turns it on for a build that compiled it off |
| The report form's address field | `config.feedback.contact.mode = .hidden` (or `PharenFeedbackContact` = `hidden`) | `.optional` | The form does not ask for, pre-fill or send an address | A served mode can move between `optional` and `required` and can hide the field; it never turns a compiled `hidden` back into asking |
| Each kind of data | Do not grant its [consent purpose](Privacy.md#consent), or withdraw it with `setConsent(granted:)` | None granted | Calls and events gated by that purpose are dropped | Compiled and runtime: your app decides |
| Rating prompts | The `ratings` policy you write in the console | No prompt from compiled rules alone | — | Served only: `config.ratings` sets thresholds, not a switch |
| Surveys (NPS and CSAT) | `enabled` in the `feedback.nps` and `feedback.csat` policy | No survey from compiled settings alone | The survey is not presented | Served only |
| A kind on the report picker | Leave it out of `config.feedback.categories`, or out of `feedback.categories` in the policy | All three kinds | The picker does not offer it; with one kind left and no Developer row, the picker is skipped. Left out in code, it stays hidden from the first launch, before any served document arrives. At least one kind remains | Narrows only: the policy can leave out more kinds and never adds back one the build left out |
| The picker's Developer row | `config.feedback.developerPanel.enabled = false`, or `feedback.developer_panel.enabled: false` in the policy | Shown on debug, ad-hoc and in-house builds | The row and the developer panel are not shown. Set in code, it holds from the first launch, before any served document arrives | Narrows only: a served `false` hides it at the next sheet, and a served `true` never shows it on a build that compiled it off, nor on a TestFlight or App Store build |
| Console output | `config.logLevel = .off` (or `PharenLogLevel` = `off`) | `nil`: `info` in a development build, `warning` in any other | The SDK writes nothing to the console; set in code, from the end of the start block on | Compiled only |

Read `Pharen.shared?.diagnostics.settings` for the diagnostics values in force once served
overrides are applied.

### Mask app-specific URL path segments

Configure masks on each host where your app puts identifiers in URLs.

```swift
config.diagnostics.network.pathMasks = [
    .init(host: "api.example.com", pathPattern: "/company/{id}/faults/by-id/{id}"),
    .prefix(host: "api.example.com", pathPattern: "/company/{id}"),
    .segments(host: "api.example.com", matching: { $0.segment.hasPrefix("acct_") })
]
```

- **Exact.** The first rule masks both IDs in `/company/demo/faults/by-id/open-fault`.
- **Prefix.** The second rule masks the company ID in descendants such as
  `/company/demo/faults/export`, which is recorded as `/company/{id}/faults/export`.
- **Segment predicate.** The third rule masks the account format across routes such as
  `/invoices/acct_demo/history`, which is recorded as `/invoices/{id}/history`.
  Returning `true` hides the entire current segment. The predicate receives a read-only
  context with `segment`, its zero-based `segmentIndex`, and the decoded `pathSegments`.
  For a relative URL in a supported header, the context contains the complete path after the
  reference resolves. Keep the input out of app logs, and use a fast, deterministic predicate
  that can run repeatedly and concurrently,
  including on URLSession delegate queues. The SDK may skip segments already hidden by
  another rule.

Use the surrounding path when a value has different meanings on different routes. This
masks `demo` in `/accounts/demo/settings` and leaves it visible in `/guides/demo/settings`.

```swift
config.diagnostics.network.pathMasks.append(
    .segments(host: "api.example.com", matching: { context in
        context.pathSegments.first == "accounts"
            && context.segmentIndex == 1
            && context.segment == "demo"
    })
)
```

Hosts and the literal parts of route patterns match case-insensitively. The predicate handles
case as your format requires. All matching rules add to the built-in masking. Use `{id}` for
each sensitive position in a route pattern. It also matches literal values at that position. If you copy an API template
such as `/company/{account}`, spell it `/company/{id}` in the mask. Use a bare host such as
`api.example.com`. An invalid pattern hides all paths on its host, and an invalid host hides
paths on every host. The SDK logs either configuration error. On a named host, it also hides
the whole path when the path exceeds 16 KiB or escaping makes the boundaries ambiguous.

Masks apply to new URLSession capture, before the trace reaches its crash window or the
request heading reaches the report. Which requests can be observed and which headers or bodies
can be kept are set by the separate trace and request-detail settings. In kept `Location`,
`Content-Location` and `Referer` headers, a reference with a masked path becomes `[redacted]`.
The SDK also hides references it cannot parse or that exceed 16 KiB. Ambiguous paths in a
reference are checked both as written and after it resolves against the request or response URL.
Use the request-detail redaction callback for identifiers in other headers and bodies.

#### Mask account IDs on a faults endpoint

For an API with a `/company/{account}/faults` endpoint, use `{id}` for the account segment.
Define the host and path once, then register the mask and optionally enable request details
for that same endpoint.

```swift
import PharenSDK

let companyFaults = (host: "api.example.com", pathPattern: "/company/{id}/faults")

Pharen.start { config in
    config.diagnostics.network.pathMasks.append(
        .init(host: companyFaults.host, pathPattern: companyFaults.pathPattern)
    )
    config.diagnostics.network.detail.routes.append(
        .path(companyFaults.host, companyFaults.pathPattern)
    )
}
```

An observed request to `/company/acme-west/faults` is recorded as
`/company/{id}/faults`. The mask works on its own. The detail route keeps eligible response
headers and bodies for failed requests and HTTP responses with status 400 or higher. It
leaves request bodies and successful requests out of request details.
To mask account IDs throughout the company API, use a `.prefix` mask for `/company/{id}`
and keep the exact detail route for faults.

## Console output

Every line the SDK writes starts with `[Pharen]`, then the level and the area it concerns, so
it reads as the SDK's in Xcode's console, in a copied console, and in any tool you paste it
into:

```text
[Pharen] info lifecycle: started sdk=x.y.z config_source=Info.plist consent=behavioral,telemetry crash_reporting=true
[Pharen] warning config: the SDK is off — no PharenIngestKey in Info.plist. Add your app's ingest key there, or start with Pharen.start(config:)
```

Values the line reports are `key=value`, so a script can read them; a value with a space, a
quote or a backslash is written in quotes, its quotes and backslashes escaped. The lines also
go to the system log under the subsystem `ai.pharen.sdk`, with the area as the category, and
`log stream --level debug --predicate 'subsystem == "ai.pharen.sdk"'` shows them alone. Without
`--level`, `log stream` leaves out `info` and `debug` lines, the start line among them; in
Console.app, turn on Include Info Messages and Include Debug Messages in the Action menu.

| Level | What it writes |
|---|---|
| `error` | Something failed that you may need to know about: data the SDK could not keep, read or send after its own recovery. |
| `warning` | Something you can fix: a missing or refused setting, an API used in a way that does nothing, a key the service refused. |
| `info` | One line when the SDK starts, and a line when the platform or your settings change what it does — held, stopped, switched off, served again. |
| `debug` | Everything else, for investigating a problem with Pharen support. |
| `off` | Nothing. |

Each level includes the ones above it. Unset, a development build — run from Xcode, on a
simulator, or signed for development — logs at `info`, so a healthy launch writes the one
`started` line; any other build logs at `warning`, and writes nothing unless something needs
your attention. Set the level on the configuration, or with the `PharenLogLevel` Info.plist key:

```swift
Pharen.start(granting: [.telemetry]) { config in
    config.logLevel = .debug
}
```

A transient failure the SDK recovers from on its own — no network, a server error, a timeout —
is `debug`: it is retried, and the events stay queued.

A development build whose evaluation key is not served writes one `warning` line that says so,
with the platform's reason and the next step for a retired key, once per launch: the SDK sends
nothing with such a key, and the app shows no error. Any other build does not write it.
