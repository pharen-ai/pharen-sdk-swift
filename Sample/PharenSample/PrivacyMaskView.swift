// Copyright (c) 2026 Pharen
// SPDX-License-Identifier: 0BSD
// See Sample/LICENSE.md for the sample license; the SDK has separate terms.

import PharenSDK
import SwiftUI

/// One field covered in every picture and recording the SDK takes, and one that is not, with
/// the report form a button away so a clip shows the difference. The cover is one modifier on
/// the view it covers.
struct MaskedFieldView: View {
    @ObservedObject var model: SampleModel
    @State private var covered = ""
    @State private var visible = ""

    var body: some View {
        Form {
            Section("Covered in pictures and recordings") {
                TextField("Type here: covered", text: $covered)
                    // `.coverRegion` fills this field's rectangle and keeps the rest of the
                    // screen. Apply it before any offset, rotation or scale: the fill covers
                    // the view's layout frame.
                    .pharenPrivacyMask(.coverRegion)
                    .accessibilityIdentifier("sample.mask.covered-field")
            }
            Section("Not covered") {
                TextField("Type here: visible", text: $visible)
                    .accessibilityIdentifier("sample.mask.visible-field")
            }
            Section {
                Button("Report a problem from this screen") { model.presentProblemForm() }
                    .accessibilityIdentifier("sample.mask.report")
            } footer: {
                if model.isRunning {
                    Text("On the report form, choose Record screen and start recording, then type in both fields and stop. The clip attached to the form shows the second field and covers the first.")
                } else {
                    Text("The SDK is off, so the report form does not open: add your ingest key to Info.plist.")
                }
            }
        }
        .navigationTitle("Masked field")
        .onAppear { model.screenAppeared("Masked field") }
    }
}

/// A whole screen kept out of every picture and recording: while it is shown, no picture of
/// the app is taken.
struct PrivateScreenView: View {
    @ObservedObject var model: SampleModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nothing on this screen appears in a picture or a recording.")
                    .font(.title3.weight(.semibold))
                Text("Start a recording from the report form, open this screen, then go back. The clip goes blank while this screen is shown and resumes when you leave it.")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        // The default mask, `.blockCapture`: no picture is taken while this view is present,
        // wherever it is drawn. Use it for a screen that shows something that is not the
        // sender's to send.
        .pharenPrivacyMask()
        .navigationTitle("Private screen")
        .onAppear { model.screenAppeared("Private screen") }
    }
}
