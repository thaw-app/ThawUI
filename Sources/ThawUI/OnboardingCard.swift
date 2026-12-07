//
//  OnboardingCard.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 René Jiménez
//  Licensed under the GNU GPLv3

import SwiftUI

/// What an onboarding card is drawn on.
public enum OnboardingCardSurface: Sendable {
    /// A flat fill and a hairline, for a window whose vibrancy is the only glass the page needs.
    case flat
    /// The panel tier of ThawGlass.
    case glass
}

public extension View {
    /// The surface an onboarding page's cards share.
    @ViewBuilder
    func onboardingCard(_ surface: OnboardingCardSurface = .flat) -> some View {
        let shape = RoundedRectangle(cornerRadius: ThawRadius.card, style: .continuous)
        switch surface {
        case .flat:
            background(shape.fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
                .overlay(shape.strokeBorder(.separator, lineWidth: 0.5))
                .clipShape(shape)
        case .glass:
            thawGlass(.panel, in: shape)
        }
    }
}

#if DEBUG
    private struct OnboardingCardPreview: View {
        let surface: OnboardingCardSurface

        var body: some View {
            HStack(spacing: ThawSpacing.inset) {
                Label("Accessibility", systemImage: "accessibility")
                    .font(ThawType.heading)
                    .padding(ThawSpacing.inset)
                    .onboardingCard(surface)
                Text("A card of sample text for the preview.")
                    .font(ThawType.detail)
                    .foregroundStyle(.secondary)
                    .padding(ThawSpacing.inset)
                    .onboardingCard(surface)
            }
            .padding()
            .frame(width: 520, height: 200)
            .background(VisualEffectBackground())
        }
    }

    #Preview("Cards, flat") {
        OnboardingCardPreview(surface: .flat)
    }

    #Preview("Cards, glass") {
        OnboardingCardPreview(surface: .glass)
    }
#endif
