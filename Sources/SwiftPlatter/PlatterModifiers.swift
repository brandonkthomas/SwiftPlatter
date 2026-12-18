//
//  PlatterModifiers.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import SwiftUI

extension View {

    /// Places a platter at the bottom of this view
    ///
    /// - Overlay rather than safeAreaInset b/c an animated safeArea change resizes scroll views
    /// out of step w/ the platter and briefly leaves an uncovered band below it (UI bug)
    /// - Scroll content gets bottom content margins of the platter's height instead; non-scrolling
    /// content can read `\.platterInset`
    /// - Both keep the expanded height while the platter is collapsed
    public func platter<P: View>(@ViewBuilder _ platter: () -> P) -> some View {
        modifier(PlatterHostModifier(platter: platter()))
    }

    /// Links this view to a view w/ the same ID in the platter's other row (expanded top
    /// row <-> collapsed row)
    ///
    /// - Need them to move between the two layouts instead of crossfading
    /// - No effect outside a platter
    public func platterMatched<ID: Hashable>(id: ID) -> some View {
        modifier(PlatterMatchedModifier(id: AnyHashable(id)))
    }

    /// Hides a platter accessory but keeps its space
    ///
    /// - Tab bar keeps the same width whether or not the accessory shows
    public func platterHidden(_ isHidden: Bool) -> some View {
        opacity(isHidden ? 0 : 1)
            .allowsHitTesting(!isHidden)
            .accessibilityHidden(isHidden)
    }

    /// Drives `isCollapsed` from this scroll view's position
    ///
    /// Collapses after scrolling down `threshold` points, expands after scrolling up the
    /// same or reaching the top
    public func platterCollapsesOnScroll(_ isCollapsed: Binding<Bool>,
                                         threshold: CGFloat = 30,
                                         animation: Animation? = .snappy(duration: 0.35)) -> some View {
        modifier(PlatterScrollCollapseModifier(isCollapsed: isCollapsed,
                                               tracker: PlatterScrollCollapseTracker(threshold: threshold),
                                               animation: animation))
    }
}

/// Overlays the platter and reports its height to the host's content
private struct PlatterHostModifier<P: View>: ViewModifier {

    // MARK: Properties

    let platter: P

    // MARK: Properties (Private, State)

    /// Platter's height while expanded
    @State private var height: CGFloat = 0

    // MARK: Views

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, height)
            .environment(\.platterInset, height)
            .overlay(alignment: .bottom) {
                platter
                    .onPreferenceChange(PlatterExpandedHeightKey.self) {
                        height = $0
                    }
            }
    }
}

/// matchedGeometryEffect in the platter's namespace (when inside a platter)
private struct PlatterMatchedModifier: ViewModifier {

    // MARK: Properties

    let id: AnyHashable

    // MARK: Properties (Private, Environment)

    @Environment(\.platterNamespace) private var namespace

    // MARK: Views

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedGeometryEffect(id: id, in: namespace)
        } else {
            content
        }
    }
}

/// Feeds scroll positions to a PlatterScrollCollapseTracker
private struct PlatterScrollCollapseModifier: ViewModifier {

    // MARK: Properties

    @Binding var isCollapsed: Bool
    @State var tracker: PlatterScrollCollapseTracker
    @State var scrollPhase: ScrollPhase = .idle
    let animation: Animation?

    // MARK: Types (Private)

    private struct Metrics: Equatable {
        var offset: CGFloat
        var maxOffset: CGFloat
    }

    // MARK: Views

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Metrics.self) { geometry in
                let offset = geometry.contentOffset.y + geometry.contentInsets.top
                // containerSize already leaves out the insets
                let maxOffset = geometry.contentSize.height - geometry.containerSize.height
                return Metrics(offset: offset, maxOffset: maxOffset)
            } action: { _, metrics in
                guard let collapsed = tracker.update(offset: metrics.offset,
                                                     maxOffset: metrics.maxOffset,
                                                     isUserScroll: scrollPhase.isUserScroll),
                      collapsed != isCollapsed else {
                    return
                }
                withAnimation(animation) {
                    isCollapsed = collapsed
                }
            }
            .onScrollPhaseChange { _, newPhase in
                scrollPhase = newPhase
            }
    }
}

extension ScrollPhase {
    var isUserScroll: Bool {
        switch self {
        case .tracking,
             .interacting,
             .decelerating:
            true
        case .animating,
             .idle:
            false
        // coverage for future releases
        @unknown default:
            false
        }
    }
}
