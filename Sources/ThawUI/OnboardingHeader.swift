//
//  OnboardingHeader.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.
//

import SwiftUI

/// An onboarding page's title and one paragraph under it, which settle into place when the page appears.
public struct OnboardingHeader: View {
    private let title: Text
    private let message: Text

    @State private var appeared = false

    public init(title: Text, message: Text) {
        self.title = title
        self.message = message
    }

    public var body: some View {
        VStack(spacing: ThawSpacing.compact) {
            title
                .font(ThawType.display)
                .multilineTextAlignment(.center)

            message
                .font(ThawType.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 460)
        }
        .scaleEffect(appeared ? 1 : 0.96)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            // A local curve because ThawMotion has no bouncy one.
            withThawAnimation(.spring(duration: 0.6, bounce: 0.3)) {
                appeared = true
            }
        }
    }
}

public extension View {
    /// Settles an onboarding flow onto a new step, and cuts to it under Reduce Motion, transitions included.
    func onboardingStepAnimation(value: some Equatable) -> some View {
        modifier(OnboardingStepAnimation(value: value))
    }
}

private struct OnboardingStepAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Value

    func body(content: Content) -> some View {
        content
            .thawAnimation(ThawMotion.settle, value: value)
            .transaction { transaction in
                if reduceMotion {
                    transaction.animation = nil
                    transaction.disablesAnimations = true
                }
            }
    }
}

#if DEBUG
    #Preview("Header") {
        OnboardingHeader(
            title: Text("Welcome to Sample"),
            message: Text("A short paragraph under the title, centred, that says what the app does.")
        )
        .padding()
        .frame(width: 560)
    }
#endif
