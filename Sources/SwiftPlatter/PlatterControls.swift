//
//  PlatterControls.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import SwiftUI

/// Glass circle button for a platter's accessories
///
/// Sized to the tab row -- outer edge must be concentric w/ the platter's corner
public struct PlatterCircleButton: View {

    // MARK: Properties (Private)

    /// Accessibility label (the button shows its icon only)
    private let title: String

    /// SF Symbol name
    private let systemImage: String

    /// Tints the icon and adds the selected trait
    private let isSelected: Bool

    private let action: () -> Void

    // MARK: Properties (Private, Environment)

    @Environment(\.platterMetrics) private var metrics
    @Environment(\.isPlatterHidden) private var isHidden

    // MARK: Init

    public init(_ title: String, systemImage: String, isSelected: Bool = false,
                action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.isSelected = isSelected
        self.action = action
    }

    // MARK: Views

    public var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: metrics.tabRowHeight, height: metrics.tabRowHeight)
                .contentShape(.circle)
                .opacity(isHidden ? 0 : 1)
        }
        .buttonStyle(.plain)
        .glassEffect(isHidden ? .identity : .regular.interactive(), in: .circle)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Plain button that dims when disabled w/ a fixed color
///
/// Not opacity or a hierarchical style -- both resolve differently while glass is
/// mid-transition and flicker
public struct PlatterButtonStyle: ButtonStyle {

    // MARK: Properties (Private, Environment)

    @Environment(\.isEnabled) private var isEnabled

    // MARK: Init

    public init() {}

    // MARK: Views

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? Color(.label) : Color(.tertiaryLabel))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == PlatterButtonStyle {

    /// See PlatterButtonStyle
    public static var platter: PlatterButtonStyle { PlatterButtonStyle() }
}
