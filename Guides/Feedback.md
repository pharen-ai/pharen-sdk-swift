# Feedback

Part of the [PharenSDK guides](../README.md#guides).

User → system. The SDK's reporting sheet is how a person sends you a report, under the `content`
purpose; your app opens it, and the sheet does the rest:

```swift
guard let feedback = Pharen.shared?.feedback else { return }   // nil until start, or with no key
feedback.presentSheet()                                       // the reporting flow, same as a shake
feedback.presentSheet(category: .bug)                         // straight to the form for one kind
let answer = feedback.presentReport(category: .bug, context: details)  // the form, with your context
feedback.reportRefusal                                        // nil, or why a report now would be refused
```

Each call that presents a form answers a `PharenFeedbackPresentation` — what came of asking. The
report calls above give it, and so do the survey calls,
[`presentNPS()` and `presentCSAT()`](#surveys-presentnps-and-presentcsat):

| answer | meaning | your app |
|---|---|---|
| `.presented` | the form is on screen, ready to send | nothing to add |
| `.refused(reason)` | feedback is refused right now, for `reason`. From a report call, reports are refused (`reportRefusal` gives the same reason) and the form opened on the refusal, saying why; from a survey call, nothing opened, and the reason is the one `reportRefusal` gives, except `.withheld` while a notice covers your app | nothing to add: the person who asked to report has been told, and the person did not ask for a survey |
| `.unavailable` | nothing opened — another of the SDK's surfaces is on screen (the reporting flow, a survey form, the rating question's card), there is no window to present from, or the screen in front is being presented or dismissed. A survey call answers this only once its policy has let the survey through | from a report call, say it could not open; from a survey call your app made on its own, nothing to add |
| `.invalidContext` | nothing opened — `presentReport`'s `context` is empty, only whitespace or past its bound | say it could not open |
| `.ineligible(reason)` | nothing opened — the survey `presentNPS()` or `presentCSAT()` asked for is not presented now, for the first rule of its policy that said no | nothing to add: the person did not ask for it |

Every call that presents one of the SDK's forms is **main-actor only** and presents in your
call's turn, so its answer is what happened. None of them is a send. The sheet calls' answer may
be ignored.

The sheet is the only way a report reaches the platform through the SDK — there is no call that
submits from a form your app draws. The form acknowledges submission itself, and the console shows delivered reports. `reportRefusal` is the same answer read before
anything opens: `.collectionOff` when the SDK is off (compiled or remote), `.consentMissing`
when `content` is not granted, `.withheld` when reports are not being provided to this install
right now. Read it to say "reports are off" in your own UI rather than offering a way to report
that cannot send; the sheet reads it too, and says so in place of the form. Free text is stored
as written, readable only with authentication, and is not logged; disclose its handling to your users.

**The platform mark.** On a plan without white-label, every step of the sheet — the picker and the
form — ends in a footnote, **Powered by Pharen**, in the language the sheet's own strings are read
in. It is plain text, not a link, and is drawn only when the configuration your app has fetched says
so: a first launch before any configuration has arrived shows none. It is not one of the strings
you can override ([Localization](Localization-and-Branding.md#localization)). The rating question's card and app notices carry no mark on
any plan.

## A report about one thing: `presentReport(category:context:)`

For a report started from something specific in your app — a result it computed, an item it
flagged — `presentReport` opens the form for one kind with **context** from your app, sent with
the report as its `context`. The form shows it after the question, first under the heading
**Sent with your report**, apart from the attachments: read-only, not a field, and shortened
after a few lines, so keep it to a line or two that tells the person what the report is about. A
tap on it shows all of it, selectable. The person may add their own words
or send the context alone; everything else about the form holds, the mark and the submission
outcome included.

```swift
@MainActor func flag(_ item: Item) {
    guard let pharen = Pharen.shared else { return }
    let details = "engine=4 strategy=\(item.strategy) members=\(item.count)"
    switch pharen.presentFeedbackReport(category: .bug, context: details) {
    case .presented, .refused:
        break                  // the form is up, or says itself why nothing can be sent
    case .unavailable, .invalidContext:
        showCouldNotOpen()     // nothing opened
    case .ineligible:
        break                  // answered only by presentNPS() and presentCSAT(), not by this call
    @unknown default:
        break                  // an answer a later SDK adds
    }
}
```

`presentReport(category:context:)` on `feedback` and `presentFeedbackReport(category:context:)`
on the facade are the same call, and answer what happened (the table above). `context` is at most **2,000 characters** (Unicode code
points; an emoji is one) and is refused whole, not shortened: one that is longer, or empty or
only whitespace, opens nothing, answers `.invalidContext`, and writes a line to the device log.
While `reportRefusal` is non-nil the form opens as `presentSheet(category:)` does — saying why in
place of its field — and the answer is `.refused` with that reason. `.unavailable` while
the reporting flow, a survey form or the rating question's card is on screen, and with nothing to
present from. Put no identifiers, file paths or absolute dates in
`context`: it is stored as the person's words are. A value you want to find, filter or read on its
own belongs in `fields`, below.

### Labeling the report: `subcategory`

A report your app opens for one purpose can say which, so it can be found and counted as that:
`presentFeedbackReport(category:subcategory:context:)` (and
`feedback.presentReport(category:subcategory:context:)`) takes the id your app uses for it in
code, which narrows `category` and rides the report as its `subcategory`. The person is not asked
to choose one; your app chose.

```swift
pharen.presentFeedbackReport(category: .bug, subcategory: "display_mismatch", context: details)
```

Where the subcategories you serve for `category` hold the id, the form shows its label under
**Sent with your report**, read-only. Where they do not — on a first launch before configuration
arrives, or before the entry is written — the id is still sent and the form shows no subcategory
line. An id is a lowercase letter followed by up to 31 lowercase letters, digits or underscores;
one that is not, or one given with `.other`, is dropped with a line in the device log, and the form
still opens and sends. The call answers as `presentFeedbackReport(category:context:)` does.

### Send declared fields with a report

Values your app already holds — which machine the person was looking at, the reading it showed, when
the data was last updated — can ride the report under names of their own:

```swift
pharen.presentFeedbackReport(
    category: .bug,
    subcategory: "display_mismatch",
    context: details,
    fields: ["machine_ref": "M-48213", "engine_hours_app": 1284.5, "data_as_of": updatedAt]
)
```

`subcategory` can be left out here, and `feedback.presentReport(category:subcategory:context:fields:)`
is the same call. Use a `String`, a standard Swift integer, `Double`, `Float`, `CGFloat`, `Bool` or
`Date`. Unwrap optional values and leave out any field whose value is unavailable.

**Declare a field before you send it.** The platform keeps the fields you have declared for the app
and drops the others when the report arrives, as it does a value that is not of the declared type
and text shaped like contact details or a credential. The rest of the report is kept. A choice is
sent as its id, as a `String`.

**The person sees each field that is sent.** The form lists them under **Sent with your report**,
read-only, in the order you declared them. Each is shown under its declared label, or under its key
where none has arrived, such as on a first launch before configuration. A `Bool` reads as Yes or No
and a `Date` in the person's own format and time zone; a choice reads as its label. Text and numbers
are shown as they are sent. A `Date` is sent as an RFC 3339 timestamp in UTC at millisecond precision.

The SDK logs why it omitted a field and sends the rest. For an individual field it names the key
when the key has a valid format and does not look like a credential. Field values stay out of
diagnostic logs.

| Dropped on the device | Rule |
|---|---|
| The key is not an id | A lowercase letter followed by up to 31 lowercase letters, digits or underscores |
| The text is too long | At most 256 characters (Unicode code points) |
| The number cannot be sent | Finite, and an integer within the signed 64-bit range |
| The date cannot be sent | Within the years 0001 to 9999 |
| A name or text value looks sensitive | Use a technical key and value. The SDK omits reserved keys such as `first_name`, `phone` and `latitude`, and text shaped like contact details or credentials, including choice IDs. |
| Too many fields are supplied | The form and report keep the first 64 locally valid fields in key order. Declare up to 20 fields in the Console. |

Keep contact details, health information and locations out of field values. Use a `String` for
long numeric references because readers that use floating-point numbers can lose digits past 2^53.
You can pass `onClose` alongside `fields` to restore your app's report button after dismissal.

### Restore your report button when the flow closes

Pass `onClose` to `presentFeedbackSheet` or `presentFeedbackReport` to update your app
when the SDK or the system sheet gesture closes the feedback flow. The callback runs once
on the main actor after dismissal, including for a sheet that opened to explain a refusal.
If the presentation returns `.unavailable` or `.invalidContext`, update your button immediately.

```swift
let presentation = pharen.presentFeedbackReport(
    category: .bug,
    context: "Coolant reading differs"
) { _ in
    restoreReportButton()
}
if presentation == .unavailable || presentation == .invalidContext {
    restoreReportButton()
}
```

The outcome is `.submitted` when the device accepted the report for delivery,
`.canceled` when the person used Cancel or confirmed that they wanted to discard
their draft, or `.dismissed` when the flow closed another way. Check the console
to confirm delivery. Moving between the picker and a report, keeping a draft
after a dismissal attempt, and backgrounding the app keep the flow open.

## Surveys: `presentNPS()` and `presentCSAT()`

Both forms use the **native** layout: system typography, colors and sheet controls.

The SDK draws two surveys. **NPS** asks how likely the person is to recommend your app, 0 to 10,
with labeled endpoints; **CSAT** asks how satisfied they are, 1 to 5, each score a number and a
word. One screen: choosing a score reveals the follow-up for its band (0–6 / 7–8 / 9–10, or
1–2 / 3 / 4–5) and an optional comment of up to 10,000 characters, and nothing is sent until the
person presses Send. Closing the form sends no score; once a comment is typed, closing asks first.
The form acknowledges submission; verify delivery in the console. The forms carry the platform
mark when your plan does. Your app learns whether a form was presented, not the score.

```swift
@MainActor func orderDelivered() {
    Pharen.shared?.feedback.presentCSAT()   // shown only if the served policy lets it be, now
}
```

A survey is presented only under the policy you serve (`feedback.nps`, `feedback.csat`); its
`enabled` is the only switch. The policy holds the wording per language, the cooldown (90 days for
NPS and 30 for CSAT unless it names one), `once_per_version` (off unless it turns it on), minimum
launches, days and sessions since a failure, and triggers. Days since install count from the
first launch on an SDK version that has the surveys, or from your first rating checkpoint if that
was earlier. Your call answers
`.ineligible(reason)`
with the first rule that said no, and `.refused` — presenting nothing — when feedback is refused
right now; `.unavailable` when there is nothing to present from or another of the SDK's surfaces is
on screen. Answers ride `content`; the form's show, dismissal and refusal ride `behavioral`.

**Asking after your app's own events.** You need not call at all. Track the moments you might ask at
— `track("order_completed")` — and the served policy for a survey or the rating prompt can name
event checkpoints: after a number of that event since install, in this app version, in this
session, or since the prompt was last shown, the SDK reaches the prompt itself, through the same
rules, at a settled moment after an optional delay. Counts stay on the device, begin when the device
first holds a rule naming the event, and need `behavioral`. The NPS form can also have a timed
checkpoint, as the rating prompt has.

**One prompt per launch.** The first prompt the SDK reaches by itself in a launch — timed or after an
event, of any kind — is the only one it reaches. Your app's own call is not refused for this, and
counts as that launch's prompt. A policy can take a kind out of the limit with
`launch_limit: exempt`; the prompt budget still bounds it.

**Report subcategories and copy.** When the policy serves a subcategory list for a kind of report,
the sheet asks for one after the kind — the served rows, then **Something else**, which chooses
none — and the report carries it; `presentReport` and the rating question's form skip the step. The
policy can also serve the picker's title and each kind's label, title, prompt and a placeholder:
served text in the person's language first, then the SDK's own string in it (your `Pharen.strings`
override still replaces that), then the served default.

**Picker options.** Your build and the policy each choose which kinds the picker offers, from the
three, and it offers the kinds in both, in its own order; at least one always remains. With one
kind left and no Developer row, the sheet skips the picker and opens that kind's form. The policy
can also hide the Developer row (`feedback.developer_panel.enabled: false`), which hides the
developer panel with it. The policy is read each time the sheet opens, so a change needs no
release, but it reaches an install only once the install has fetched it. To keep a kind hidden
from the first launch, leave it out in code (`config.feedback.categories = [.bug, .idea]`); the
policy can narrow further, never add it back. To keep the Developer row hidden from the first
launch, set it off in code: `config.feedback.developerPanel.enabled = false`. A form your app
opens for a kind, with `presentFeedbackSheet(category:)` or `presentReport`, is not affected.

## Shake to send feedback (+ the dev build panel)

By default, a device shake presents the SDK's reporting flow — in your app's voice, localized in
the reader's language, with the platform mark at its foot on a plan without white-label. It
opens on a compact picker
titled **Need help?**, asking what kind of report this is — **Report a problem**, **Suggest an
improvement**, **Ask a question** — and the choice opens a form already carrying that title and that question,
with a photo picker and a screenshot of the frame at the moment of the shake (taken *before*
any of it appears, so the picture does not show the surface that asked for it). The chosen kind
travels with the report as its category.

A picker a shake opened closes itself, silently, if nobody touches it; a touch anywhere on it, or
choosing any option, cancels that. A form a shake opened because the picker had one kind to offer
closes the same way, until it is touched or typed in. A form somebody chose does not close by
itself.

Prefer an explicit trigger, or no shake at all? Set `shake.enabled` to `false` and call
`Pharen.shared?.presentFeedbackSheet()` from your own button or settings row; it works whether
or not shake is on. Your own trigger can skip the picker: `presentFeedbackSheet(category: .bug)`
opens that form directly, for a settings row that has already asked the question.

Shake is a property of the build, not of a distribution channel: an app that wants it only in
internal builds sets `shake.enabled` from its own build configuration. Remote config can
only narrow it — a remote `false` turns the surface off on the next shake without a release, and a
remote `true` does not switch it on for an app that compiled it off.

When feedback cannot be delivered — collection off, `content` not granted, or reports withheld —
the picker says so instead of offering ways to report, using `PharenFeedbackRefusal.message`. While reports are withheld or nothing is being collected, a shake
presents nothing, except on a build that carries the developer panel, which a developer reaches
through the same sheet.

## Attachments on the form

Every report form — the one a shake opens, `presentFeedbackSheet`, and `presentFeedbackReport` —
offers an **Add attachment** menu where attachments are on, in this order: **Choose from Photos**; **Take photo**, where your
build turns the camera on and the device has one; **Take screenshot**, where pictures of your app's screens are on;
and **Record screen**, where your build also turns recordings on. Choose from Photos offers videos
as well where recordings are on. Under the `health` and `location` default the screenshot and the
recording are hidden, and the two photo options stay, with videos from Photos where recordings
are on.

### Taking a photo

The camera is off until your build turns it on, whether or not your app uses the camera itself:

```swift
Pharen.start { config in
    config.diagnostics.attachments.camera.enabled = true
}
```

Your app's `Info.plist` must also declare `NSCameraUsageDescription`. The first time a person takes
a photo, iOS asks for camera access with those words, so word them to cover a photo attached to a
problem report as well as your app's own use of the camera. Only your app's `Info.plist` can supply
them: the SDK cannot. With the camera on and no description, **Take photo** is not offered, since
iOS ends an app that opens the camera without one, and the SDK logs a warning as it starts; the
developer panel's **Take photo** line says what keeps the camera off on the device in hand.

Where the person has turned camera access off for your app, **Take photo** still shows, and
taking a photo says the camera is off and offers to open your app's page in Settings, in the
SDK's words in the person's language. For your own, define `pharen.feedback.attachment.cameraOffTitle`
and `pharen.feedback.attachment.cameraOffMessage` in your `Pharen.strings`, one per language (see
[Localization and branding](Localization-and-Branding.md)). Where a restriction on the device bars the camera, which the person cannot lift in
Settings, the option is not shown.

A photo taken from the form is held in memory until Send and is
never written to the photo library. Every picture is shown as a removable thumbnail before Send
and re-encoded from its pixels, so no location, time or camera metadata reaches the report.

A photo the person picks or takes starts at 2,048 px on its longest edge, or at
`attachments.maxLongestEdgePixels` where your build set that higher; screenshots and recordings use
`maxLongestEdgePixels` (1,440 px by default). Every picture fits `maxBytes`: one that does not at
its first edge is encoded at lower quality, then at a smaller edge. A photo keeps a quality of at
least 0.45 (or your `minQuality`, where higher) and, with the default limits, steps down
2,048 → 1,600 → 1,440 → 1,024 px, because small text in a photo is the first thing a lower quality
loses. A person can crop a picture to what it is meant to show before sending it. Crop, Pixelate and
the pen also work without dragging: buttons place a box (a circle for the pen), move it and resize it
in steps, and Apply makes the edit, as does Done or choosing another tool. The buttons are hidden until
the person opens them with the button beside Undo and Redo, or start shown while VoiceOver or Switch
Control is on; the same actions are on the picture for VoiceOver. A photo is shown
full size, and cropped, from a copy held in memory and never sent: 4,096 px on its longest edge, or
your `maxLongestEdgePixels` where that is larger, and never larger than the photo itself. The part
they keep is encoded from that copy, at up to the starting edge, so it can keep detail the whole
photo's encode left out. Where no copy could be made, the photo is shown and cropped as it will be
sent. A photo sent without an edit is encoded from the original as above. The form holds the
pictures to the report's room as they are added: one that would not fit in `maxBundleBytes` beside
the rest of the report, as it stands at that moment and not counting its request details and log, is
not added, the form says there is no room for it, and the report records an attachment refused over
budget, even where the person then makes room and adds it again. Where the photo of the screen was
itself refused as the form opened, for a private view for example, the report gives that reason
instead. An edit that would not fit is not saved, and the picture stays as it was. A report from the
form is sent with every picture the person added or not at all. Where the pictures together with the
rest of the report pass `maxBundleBytes`, the parts the SDK collected make room first: the oldest
request details leave, then the oldest log lines. A part cut short is marked `truncated`, and one
left with nothing is recorded as omitted over budget. With the default limits that leaves room.
Where it does not (a low `maxBundleBytes` and a network trace that grew after the last picture was
added, for example), Send does not go through, and the form says the report is too large and asks
the person to remove pictures until it sends.

## The reporter's address

A report can carry a way to reach the person who wrote it, so you can answer them. **This is on
by default** (`feedback.contact.mode` is `.optional`), and taking that default means your app
collects an email address, stored beside the install id: the SDK's privacy manifest declares it
(Email Address, linked, app functionality), and your App Privacy answers name it, and Device ID
and what the install sends as linked too. To collect nothing, set `feedback.contact.mode` to `.hidden`, or the `PharenFeedbackContact`
Info.plist key to `hidden`; to insist on one, `.required`.

The address is not sent on the event stream. It travels by its own call once the report has been
accepted, and a report is not delayed or lost because that call failed — so a person's report
reaches you whether or not they chose to leave an address. The field pre-fills from the email
trait you passed to `identify`, and otherwise from the last address typed on that device, which
is kept locally and sent only as part of a submission. It is editable and clearable, and clearing
it is what forgets it. Withdrawing `content` or `identity` consent deletes everything the install is
holding.

Remote configuration can move an asking app between `optional` and `required`, and can hide the
field — it does not widen a build that compiled `.hidden` back into asking.

## Diagnostics on the form

What the SDK collects for a report where your build turned it on — how the device was doing, the
app's log, the screens and taps before the report, and request details — shows on the form as one
**Diagnostics** item under **Sent with your report**, naming what it holds. A tap opens the list;
the person can remove each one, and the item leaves the form once the last is gone. The app's
version and build, the device model, the operating-system version, the locale, the last screen
your app named, and your context and fields stay on the report. So do the network trace and
breadcrumbs, which are sent only while `telemetry` is granted.

Device details open to show the person's own figures as sent: free storage first, then the device's
temperature, the battery where your app has turned battery monitoring on, and the connection and
orientation. The app's own performance readings (its memory and processor use) are counted there,
not shown: they measure your app, not the person. The report carries every reading.

Steps record screens and taps in UIKit: a screen by the name your app gives it with `Pharen.screen`
or by its view controller's class, and a tap by the control's class and accessibility identifier. In
SwiftUI, a screen is recorded by the name your app gives it with `pharenScreen(_:)` or
`Pharen.screen`, or else by the class of the hosting controller that shows it, a generic name that
says little, so name each SwiftUI screen: apply `pharenScreen(_:)` to the view each page shows,
inside a navigation stack or tab view rather than around one. A screen named with `pharenScreen(_:)`
is recorded under the name as it appears, carrying its title as any screen does, and again as a
named view comes to it or takes a new name: a sign-in view giving way to home is a screen of its
own. Give each
screen one name, on the view the screen shows. A named view that leaves records nothing, so the
steps stay on a named overlay, such as a sign-in view drawn over home, after it closes, until
another screen is recorded; names nested in one screen are each recorded as they appear; and a
named view that a lazy stack loads as it scrolls into view records a step then. A change that brings
no named view and renames none, such as switching between named views by opacity or hiding or
showing one, records no step. SwiftUI draws its controls
without a class of their own, so a tap in SwiftUI is recorded by the name your app gives the tapped
view with `pharenStepName(_:)`, and a tap on a view your app does not name records
only that the person tapped, and on which screen. A tap on a view your app draws over a named one in the same screen,
such as an overlay, is recorded with the name of the view beneath, unless the view on top is named
and smaller. A tap on UIKit content inside SwiftUI, such as a switch, or on SwiftUI content inside a
UIKit control or cell, is recorded as a tap in UIKit is; when that view has an accessibility
identifier of its own, the smaller of it and the named view gives the step its name. The app's log
and the steps do not open. Each row shows that it rides, how many lines or steps it holds and what
it is for, and offers Remove. Both are written in your code's terms for your team, so the person
sending the report does not read them: leave secrets, credentials, health data and other people's
data out of `Pharen.log` (its subsystem and category names included), the names you give screens and
views and your accessibility identifiers, and cover both in your privacy notice. Before a log line's
message or a step is kept, the SDK replaces what looks like a credential (a password or token value,
an authorization header, a JSON Web Token, a password in a URL), a card number or an email address
with `[redacted]`. That catches common shapes, not every one, so it backs up what you leave out
rather than standing in for it. A tap records the tapped control's accessibility identifier even
with on-screen text off, so mark a keypad built from buttons, and any control whose identifier or
label shows what was entered, with `pharenPrivacyMask`: a tap on a masked view, or inside its
rectangle, is not recorded. Key presses on the on-screen keyboard, taps on its suggestions, and taps
on what your app shows with the keyboard, such as an input accessory view, a custom input view or a
keyboard toolbar, are not recorded; a keypad your app draws in its own view is the app's, and needs
the mask. While a view masked in SwiftUI shows, screens record no title, and taps in its window no
label. A mark on the own view of a view controller a SwiftUI screen embeds
withholds that screen's title, as a mark on the screen's own view does, and so does a mark on the
own view of a navigation, tab, split or page controller it embeds; the view controllers such a
controller shows are not part of the SwiftUI screen. A view masked in SwiftUI that appears later, as
content that loads does, takes the title back from the steps of every screen then showing, as
marking a UIKit screen's own view after it appears takes back that screen's. So does a mark that
comes later to a view controller a SwiftUI screen embeds, or a marked one the screen embeds later,
once it appears, for that SwiftUI screen; a report started before then carries the title. Keep what
a mask covers out of navigation titles too, since a back button shows the title once the masked
screen has gone. By default a marked view keeps the screen out of any picture while it shows;
`.coverRegion` fills only its rectangle and keeps the rest. See [Field
diagnostics](Field-Diagnostics.md). On-screen text in steps is your build's choice
alone; the served configuration can turn it off, never on. Your team reads everything on the report,
and, on a build that carries the developer panel, under the panel's **Diagnostics** section, which
shows every part a report started now carries in full, with nothing to remove.

While the person has granted `health` or `location`, the SDK keeps none of the app's log, whatever
your build sets: what it held goes when the grant is made, and the platform's log is read only from
when the grant is withdrawn. The log cannot be shown before Send, and a line could carry the data
that grant is for. Steps keep riding under either grant, without on-screen text: no screen title or
control label is read, whatever `onScreenText` says, and the steps already held lose theirs when the
grant is made. A step then carries only the names your code gives screens and views, their
accessibility identifiers, and for a tap the class of the control tapped. The SDK cannot catch health data or a location your app writes on an
install that never granted the purpose, or into those names, so keep both out of the log, the names
and the identifiers.

On builds that are not the one customers get — debug builds, ad-hoc or development-signed
installs, and in-house (enterprise) builds — the picker also carries a
**Developer** row opening the dev build panel: build identity, install date, SDK and endpoint
info, granted consent purposes, and an update check that offers an in-place install link when a
newer build exists. The check runs only when the panel opens, and sends nothing about the
device. Store and TestFlight installs do not show the Developer row, and your build or a policy
can hide it on the others (see **Picker options** above).

On debug and ad-hoc builds the panel ends with a **Crash test** section: **Crash the app** asks
first, then closes the app with the same test crash `Pharen.crashTest()` raises, which is
reported the next time the app opens, as any crash is: with `telemetry` granted, while the platform
serves the install. An in-house build does not offer it, and a build that turns
crash reporting off says so in its place.

On every such build but an in-house one, the panel's SDK section also shows the SDK version's
stage — "1.2.0 · Deprecated", in words beside a symbol — its end-of-support and end-of-life
dates, the version to upgrade to, whether new development on it is still accepted, and this
install's service state.
