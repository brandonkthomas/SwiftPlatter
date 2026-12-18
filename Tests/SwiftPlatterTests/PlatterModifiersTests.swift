//
//  PlatterModifiersTests.swift
//  SwiftPlatterTests
//

import SwiftUI
import Testing
@testable import SwiftPlatter

/// Which scroll phases mean the reader is moving the content?
struct ScrollPhaseUserScrollTests {

    /// Finger down, dragging, and coasting after letting go
    @Test func touchAndCoastingAreUserScrolls() {
        #expect(ScrollPhase.tracking.isUserScroll)
        #expect(ScrollPhase.interacting.isUserScroll)
        #expect(ScrollPhase.decelerating.isUserScroll)
    }

    /// An animated scrollTo reports .animating; one without animation stays .idle
    @Test func appScrollsAreNotUserScrolls() {
        #expect(!ScrollPhase.animating.isUserScroll)
        #expect(!ScrollPhase.idle.isUserScroll)
    }
}
