//
//  PlatterLayoutTests.swift
//  SwiftPlatterTests
//

import CoreGraphics
import Testing
@testable import SwiftPlatter

/// Corner radii stay concentric w/ whatever sits in each corner
struct PlatterCornerRadiiTests {

    let metrics = PlatterMetrics()

    /// Capsule row on top, tab row on the bottom (50 / 2 + 6 and 62 / 2 + 6)
    @Test func expandedCapsuleRowUsesItsHeightOnTopAndTabRowOnBottom() {
        let radii = PlatterCornerRadii(metrics: metrics, topRowStyle: .capsule(height: 50),
                                       isCollapsed: false, hidesTabRow: false)

        #expect(radii.top == 31)
        #expect(radii.bottom == 37)
    }

    /// A panel has no fixed height, so its top corners follow the tab row's
    @Test func panelMatchesBottomCorners() {
        let radii = PlatterCornerRadii(metrics: metrics, topRowStyle: .panel,
                                       isCollapsed: false, hidesTabRow: false)

        #expect(radii.top == radii.bottom)
        #expect(radii.bottom == 37)
    }

    /// No top row lays out the same as a panel (tab row in every corner)
    @Test func noTopRowMatchesBottomCorners() {
        let radii = PlatterCornerRadii(metrics: metrics, topRowStyle: nil,
                                       isCollapsed: false, hidesTabRow: false)

        #expect(radii == PlatterCornerRadii(metrics: metrics, topRowStyle: .panel,
                                            isCollapsed: false, hidesTabRow: false))
    }

    /// Collapsed is a single row, so all four corners match (44 / 2 + 6)
    @Test func collapsedIsAFullCapsule() {
        let radii = PlatterCornerRadii(metrics: metrics, topRowStyle: .capsule(),
                                       isCollapsed: true, hidesTabRow: false)

        #expect(radii.top == 28)
        #expect(radii.bottom == 28)
    }

    /// Without its tab row, the top row sits in all four corners (e.g. typing in search)
    @Test func hiddenTabRowUsesTopRowForBothCorners() {
        let radii = PlatterCornerRadii(metrics: metrics, topRowStyle: .bare(height: 50),
                                       isCollapsed: false, hidesTabRow: true)

        #expect(radii.top == 31)
        #expect(radii.bottom == 31)
    }
}

/// Scroll distance and direction decide when the platter collapses or expands
struct PlatterScrollCollapseTrackerTests {

    /// Small scrolls leave it alone; passing the threshold collapses
    @Test func collapsesAfterScrollingDownPastThreshold() {
        var tracker = PlatterScrollCollapseTracker(threshold: 30)

        #expect(tracker.update(offset: 20, maxOffset: 1000) == nil)
        #expect(tracker.update(offset: 40, maxOffset: 1000) == true)
    }

    /// Distance counts from where the scroll changed direction, not from the top
    @Test func expandsAfterScrollingUpPastThreshold() {
        var tracker = PlatterScrollCollapseTracker(threshold: 30)
        _ = tracker.update(offset: 200, maxOffset: 1000)

        #expect(tracker.update(offset: 180, maxOffset: 1000) == nil)
        #expect(tracker.update(offset: 160, maxOffset: 1000) == false)
    }

    /// Always expanded at the top, whatever the scroll distance
    @Test func expandsNearTheTop() {
        var tracker = PlatterScrollCollapseTracker()
        _ = tracker.update(offset: 200, maxOffset: 1000)

        #expect(tracker.update(offset: 5, maxOffset: 1000) == false)
    }

    /// The bottom bounce moves back up but isn't a real scroll up (it would expand)
    @Test func ignoresTheBottomBounce() {
        var tracker = PlatterScrollCollapseTracker()
        _ = tracker.update(offset: 900, maxOffset: 1000)

        #expect(tracker.update(offset: 1010, maxOffset: 1000) == nil)
        #expect(tracker.update(offset: 999, maxOffset: 1000) == nil)
    }
}

/// Scrolls started by the app (e.g. scrollTo) shouldn't move the platter
struct PlatterScrollCollapseTrackerProgrammaticTests {

    /// However far the app scrolls, in either direction, the platter stays as it was
    @Test func ignoresProgrammaticScrolls() {
        var tracker = PlatterScrollCollapseTracker(threshold: 30)

        #expect(tracker.update(offset: 500, maxOffset: 1000, isUserScroll: false) == nil)
        #expect(tracker.update(offset: 200, maxOffset: 1000, isUserScroll: false) == nil)
    }

    /// The top always expands, even when the app scrolled there (e.g. a status bar tap)
    @Test func programmaticScrollToTopStillExpands() {
        var tracker = PlatterScrollCollapseTracker(threshold: 30)
        _ = tracker.update(offset: 500, maxOffset: 1000, isUserScroll: true)

        #expect(tracker.update(offset: 0, maxOffset: 1000, isUserScroll: false) == false)
    }

    /// The app's 500 points don't count toward the reader's own 30
    @Test func userDistanceStartsWhereProgrammaticScrollEnded() {
        var tracker = PlatterScrollCollapseTracker(threshold: 30)
        _ = tracker.update(offset: 500, maxOffset: 1000, isUserScroll: false)

        #expect(tracker.update(offset: 510, maxOffset: 1000, isUserScroll: true) == nil)
        #expect(tracker.update(offset: 540, maxOffset: 1000, isUserScroll: true) == true)
    }
}
