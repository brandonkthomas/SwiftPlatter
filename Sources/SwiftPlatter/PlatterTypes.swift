//
//  PlatterTypes.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import SwiftUI

/// One tab in the platter's tab bar
public struct PlatterTab<Tab: Hashable>: Identifiable {

    // MARK: Properties

    /// Written to the platter's selection when this tab is chosen
    public var tab: Tab

    /// Accessibility label (the bar shows icons only)
    public var title: String

    /// SF Symbol name
    public var systemImage: String

    public var id: Tab { tab }

    // MARK: Init

    public init(_ tab: Tab, title: String, systemImage: String) {
        self.tab = tab
        self.title = title
        self.systemImage = systemImage
    }
}

/// How does the platter frame a top row?
public enum PlatterRowStyle: Equatable, Sendable {

    /// Wrapped in an interactive glass capsule of this height
    ///
    /// Consecutive capsule rows share one capsule -- only their content transitions, so
    /// the glass edge stays put (e.g. passage picker <-> verse actions)
    case capsule(height: CGFloat = 50)

    /// Drawn as-is at this height; the row brings its own glass (e.g. a search field)
    case bare(height: CGFloat = 50)

    /// Free-height panel; clipped to its slot while it animates in/out so it can't spill
    /// over the tab row
    case panel

    // MARK: Properties (Computed)

    /// Fixed row height (nil for a panel)
    var height: CGFloat? {
        switch self {
        case .capsule(let height), .bare(let height): height
        case .panel: nil
        }
    }

    var isPanel: Bool { self == .panel }
}

/// A top row kind -- conform an enum of the app's rows to this
///
/// The platter transitions between rows by identity and lays them out by style
public protocol PlatterRow: Hashable {
    var platterRowStyle: PlatterRowStyle { get }
}

/// When does the platter draw its own glass behind its rows?
public enum PlatterBackground: Sendable {

    /// While collapsed or showing a top row; a tab bar and circle buttons alone carry
    /// their own glass, so the platter's is hidden then
    case automatic
    case visible
    case hidden
}

/// Platter sizes and spacing -- read from env, set w/ `.platterMetrics(_:)`
public struct PlatterMetrics: Sendable {

    // MARK: Properties

    /// Inset between the platter's edge and its rows
    public var padding: CGFloat = 6

    /// Gap between the top row and the tab row
    public var rowSpacing: CGFloat = 6

    /// Tab row height; also the diameter of circle accessories
    public var tabRowHeight: CGFloat = 62

    /// Collapsed row height
    public var collapsedHeight: CGFloat = 44

    /// Visible tab bar capsule width; shrinks toward the minimum when the platter is
    /// narrow (wide side margins, extra accessories)
    public var tabBarWidth: ClosedRange<CGFloat> = 150...210

    /// Gap between the tab bar and accessories
    public var accessorySpacing: CGFloat = 8

    /// Gap between the platter and the screen's left/right edges
    public var horizontalMargin: CGFloat = 28

    /// Gap between the platter and the bottom safe area
    public var bottomMargin: CGFloat = 4

    /// How far in from each side does a standalone UITabBar draws its capsule?
    /// - Platter widens bar by this much so the capsule fills its slot (TODO: only measured on iOS 27.2)
    public var tabBarCapsuleInset: CGFloat = 20

    /// How far above its vertical center does a standalone UITabBar draws its capsule?
    /// - Platter shifts bar down by this much (TODO: only measured on iOS 27.2)
    public var tabBarCapsuleOffset: CGFloat = 10

    // MARK: Init

    public init() {}
}

extension EnvironmentValues {

    /// Platter sizes and spacing
    @Entry public var platterMetrics = PlatterMetrics()

    /// How much of the host's bottom does the platter cover?
    ///
    /// platter = overlay so safe area doesn't include it ... non-scrolling
    ///   content (e.g. empty states) pads by this to center in the visible area
    @Entry public var platterInset: CGFloat = 0

    /// Shared by the platter's expanded and collapsed rows (see `platterMatched(id:)`)
    @Entry var platterNamespace: Namespace.ID?
}

extension View {

    /// Sets the metrics for platters and platter accessories in this view
    public func platterMetrics(_ metrics: PlatterMetrics) -> some View {
        environment(\.platterMetrics, metrics)
    }
}
