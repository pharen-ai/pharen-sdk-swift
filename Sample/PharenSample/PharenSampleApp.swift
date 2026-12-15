// Copyright (c) 2026 Pharen
// SPDX-License-Identifier: 0BSD
// See Sample/LICENSE.md for the sample license; the SDK has separate terms.

import PharenSDK
import SwiftUI

@main
struct PharenSampleApp: App {
    // Push needs an application delegate: Apple hands the token only to one. PushAppDelegate is
    // the whole of it, ready to copy; it registers for the token and never asks for permission.
    @UIApplicationDelegateAdaptor(PushAppDelegate.self) private var appDelegate

    init() {
        // One call, as early as possible. The key and the launch-time consent come from
        // Info.plist (`PharenIngestKey`, `PharenConsentGrantedAtBuild`) — the plist form, so the
        // settings screen can show the launch grant even with no key; in your app,
        // `Pharen.start(granting:)` is the line to prefer, where a reviewer sees it. With no
        // key the SDK stays off and `start` returns nil — the recommended way to keep a
        // local build silent. The block that follows changes the parsed configuration before
        // the SDK starts: it lets a person record the app from the report form, or choose a
        // short video from Photos. It leaves pictures unset, so the settings screen still shows
        // consent deciding the pictures default, and a recording follows that answer. It also
        // turns on steps: a report carries the screens opened and the rows tapped before it, by
        // the names `pharenScreen` and `pharenStepName` give them, and never any text on screen.
        Pharen.start { config in
            config.diagnostics.attachments.screenRecording.enabled = true
            config.diagnostics.steps.enabled = true
        }
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
        }
    }
}
