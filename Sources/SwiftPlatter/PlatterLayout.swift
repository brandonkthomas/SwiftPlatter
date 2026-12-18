//
//  PlatterLayout.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import CoreGraphics

/// Corner radii for the platter's glass -- concentric w/ whatever sits in each corner
struct PlatterCornerRadii: Equatable {

    // MARK: Properties

    var top: CGFloat
    var bottom: CGFloat

    // MARK: Init

    init(metrics: PlatterMetrics,
         topRowStyle: PlatterRowStyle?,
         isCollapsed: Bool,
         hidesTabRow: Bool) {
        let topRowRadius = topRowStyle?.height.map { $0 / 2 + metrics.padding }

        if isCollapsed {
            bottom = metrics.collapsedHeight / 2 + metrics.padding
        } else if hidesTabRow, let topRowRadius {
            bottom = topRowRadius
        } else {
            bottom = metrics.tabRowHeight / 2 + metrics.padding
        }

        // collapsed is one row (a full capsule)
        // panels have no fixed height so their top corners must match the bottom ones
        top = isCollapsed ? bottom : (topRowRadius ?? bottom)
    }
}

/// Decides when scrolling should collapse or expand the platter
///
/// Collapses after scrolling down `threshold` points in one direction, expands after
/// scrolling up the same; always expanded near the top; ignores the bottom bounce
public struct PlatterScrollCollapseTracker {

    // MARK: Properties

    /// Distance (in points) to scroll in one direction before collapsing/expanding
    public var threshold: CGFloat

    // MARK: Properties (Private)

    /// Offset from the previous update
    private var lastOffset: CGFloat = 0

    /// Offset where the current scroll direction began
    private var directionOrigin: CGFloat = 0

    private var isScrollingDown = true

    // MARK: Init

    public init(threshold: CGFloat = 30) {
        self.threshold = threshold
    }

    // MARK: Functions

    /// Collapsed state to apply for this scroll position (nil = leave it alone)
    ///
    /// - Parameter offset: content offset from the top (0 at rest)
    /// - Parameter maxOffset: largest offset before the bottom bounce
    public mutating func update(offset: CGFloat,
                                maxOffset: CGFloat,
                                isUserScroll: Bool = true) -> Bool? {
        defer { lastOffset = offset }

        // did we scroll to top?
        if offset <= 8 {
            return false
        }
        if offset >= maxOffset - 2 {
            return nil
        }

        let down = offset > lastOffset
        if down != isScrollingDown {
            isScrollingDown = down
            directionOrigin = lastOffset
        }

        // ignore scrolls from i.e. ScrollProxy
        // reader's travel starts where it ended
        guard isUserScroll else {
            directionOrigin = offset
            return nil
        }

        let travel = offset - directionOrigin
        if travel > threshold { return true }
        if travel < -threshold { return false }
        return nil
    }
}
