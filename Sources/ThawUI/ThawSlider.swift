//
//  ThawSlider.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// The system slider with a readout of its value, or a title above it when `showsValue` is on.
public struct ThawSlider<Value: BinaryFloatingPoint, ValueLabel: View>: View where Value.Stride: BinaryFloatingPoint {
    @Binding private var value: Value

    private let bounds: ClosedRange<Value>
    private let step: Value?
    private let reversed: Bool
    private let fillsFromCenter: Bool
    private let showsValue: Bool
    private let unit: String?
    private let valueLabel: ValueLabel

    public init(
        value: Binding<Value>,
        in bounds: ClosedRange<Value>,
        step: Value? = nil,
        reversed: Bool = false,
        fillsFromCenter: Bool = false,
        showsValue: Bool = false,
        unit: String? = nil,
        @ViewBuilder valueLabel: () -> ValueLabel
    ) {
        self._value = value
        self.bounds = bounds
        self.step = step
        self.reversed = reversed
        self.fillsFromCenter = fillsFromCenter
        self.showsValue = showsValue
        self.unit = unit
        self.valueLabel = valueLabel()
    }

    public init(
        _ valueLabelKey: LocalizedStringResource,
        value: Binding<Value>,
        in bounds: ClosedRange<Value>,
        step: Value? = nil,
        reversed: Bool = false,
        fillsFromCenter: Bool = false,
        showsValue: Bool = false,
        unit: String? = nil
    ) where ValueLabel == Text {
        self._value = value
        self.bounds = bounds
        self.step = step
        self.reversed = reversed
        self.fillsFromCenter = fillsFromCenter
        self.showsValue = showsValue
        self.unit = unit
        self.valueLabel = Text(valueLabelKey)
    }

    public var body: some View {
        if showsValue {
            // A titled slider reads like Dock's Size and Magnification: its title and value above the track.
            VStack(alignment: .leading, spacing: ThawSpacing.tight) {
                HStack(spacing: ThawSpacing.tight) {
                    valueLabel
                    Spacer(minLength: ThawSpacing.base)
                    valueText
                }
                .font(ThawType.sublabel)
                .foregroundStyle(ThawInk.supporting)
                slider
            }
        } else {
            HStack(spacing: ThawSpacing.base) {
                slider
                valueLabel
                    .font(ThawType.detail)
                    .foregroundStyle(ThawInk.supporting)
                    .frame(minWidth: Self.readoutWidth, alignment: .trailing)
            }
        }
    }

    /// The system slider: a tick under each step when there are few enough to tell apart, and a fill that
    /// grows from the middle when the default sits there.
    @ViewBuilder
    private var slider: some View {
        if let step, Self.marksSteps(in: bounds, step: step) {
            Slider(
                value: shownValue,
                in: bounds,
                step: Value.Stride(step),
                neutralValue: neutralValue,
                label: { valueLabel },
                currentValueLabel: { valueLabel },
                tick: { SliderTick($0) }
            )
            .labelsHidden()
        } else {
            // A step too fine to mark still snaps, by rounding; the system draws a tick for every step it's given.
            Slider(value: snapped(shownValue), in: bounds, neutralValue: neutralValue, label: { valueLabel }, currentValueLabel: { valueLabel })
                .labelsHidden()
                // VoiceOver's increment would otherwise move a fraction of the range, not one step.
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: nudge(by: 1)
                    case .decrement: nudge(by: -1)
                    @unknown default: break
                    }
                }
        }
    }

    /// One step on screen; a reversed slider runs right to left, so the value moves the other way.
    private func nudge(by sign: Value) {
        let increment = step ?? (bounds.upperBound - bounds.lowerBound) / 100
        let delta = reversed ? -sign * increment : sign * increment
        value = min(bounds.upperBound, max(bounds.lowerBound, value + delta))
    }

    private func snapped(_ binding: Binding<Value>) -> Binding<Value> {
        guard let step, step > 0 else { return binding }
        return Binding(
            get: { binding.wrappedValue },
            set: { binding.wrappedValue = bounds.lowerBound + (($0 - bounds.lowerBound) / step).rounded() * step }
        )
    }

    private var valueText: some View {
        HStack(spacing: ThawSpacing.hairline) {
            Text(value.formatted())
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
            if let unit {
                Text(unit)
            }
        }
        .thawAnimation(ThawMotion.quick, value: Double(value))
    }

    /// Wide enough for readouts such as "2.5 seconds", so the track keeps its length as the value changes.
    static var readoutWidth: CGFloat {
        72
    }

    /// Ticks mark every step, as System Settings' sliders do, until they would crowd the track.
    static func marksSteps(in bounds: ClosedRange<Value>, step: Value) -> Bool {
        guard step > 0 else { return false }
        return (bounds.upperBound - bounds.lowerBound) / step <= 16
    }

    /// Where the fill starts: the middle for a centred default, and the far end for a reversed slider.
    private var neutralValue: Value? {
        if fillsFromCenter {
            return (bounds.lowerBound + bounds.upperBound) / 2
        }
        return reversed ? bounds.upperBound : nil
    }

    /// A reversed slider runs right to left, so the track shows the mirror of the value.
    private var shownValue: Binding<Value> {
        guard reversed else { return $value }
        return Binding(
            get: { bounds.lowerBound + bounds.upperBound - value },
            set: { value = bounds.lowerBound + bounds.upperBound - $0 }
        )
    }
}

#if DEBUG
    private struct ThawSliderPreview: View {
        @State private var plain = 0.5
        @State private var stepped = 3.0
        @State private var reversed = 0.3
        @State private var centered = 0.0
        @State private var disabled = 0.6

        var body: some View {
            Form {
                ThawSlider("Plain", value: $plain, in: 0 ... 1)
                ThawSlider("Stepped with value", value: $stepped, in: 0 ... 10, step: 1, showsValue: true, unit: "s")
                ThawSlider("Reversed", value: $reversed, in: 0 ... 1, reversed: true)
                ThawSlider("From center", value: $centered, in: -1 ... 1, fillsFromCenter: true)
                ThawSlider("Disabled", value: $disabled, in: 0 ... 1)
                    .disabled(true)
            }
            .formStyle(.grouped)
            .frame(width: 460, height: 320)
        }
    }

    #Preview("Slider") {
        ThawSliderPreview()
    }
#endif
