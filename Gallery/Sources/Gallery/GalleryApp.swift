//
//  GalleryApp.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import ThawUI

@main
struct GalleryApp: App {
    var body: some Scene {
        Window("ThawUI Gallery", id: "gallery") {
            GalleryView()
                .frame(minWidth: 560, minHeight: 640)
        }
        .defaultSize(width: 620, height: 900)
    }
}

struct GalleryView: View {
    @State private var undoNotice: ThawUndoNotice?

    var body: some View {
        Form {
            TooltipSection()
            PanelSection()
            MatchSection()
            LandingSection()
            HUDSection()
            GlideSection()
            PageSection()
            RingSection()
            RecorderSection()
            HeldCapsSection()
            ProgressSection()
            UndoSection(notice: $undoNotice)
            LiftSection()
            ExitSection()
        }
        .formStyle(.grouped)
        .thawUndoBar($undoNotice, undoTitle: "Undo")
    }
}
