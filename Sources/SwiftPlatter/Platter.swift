//
//  Platter.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import SwiftUI

/// Liquid Glass bottom platter: tab bar + trailing accessories, an optional top row above
/// them, and a collapsed single-row form
///
/// Expanded:   \[  top row (capsule | bare | panel)           \]
///             \[  tab bar                accessory accessory  \]
/// Collapsed:  \[  (current tab)  compact row                  \]
///
/// Host it w/ `.platter { Platter(...) }` so content scrolls clear of it
public struct Platter<Tab: Hashable, Row: PlatterRow, Top: View, Compact: View, Accessories: View>: View {

    // MARK: Properties (Private)

    /// Selected tab; may be a value not in `tabs` (e.g. a search screen opened from an
    /// accessory) -- the bar then shows no selection
    @Binding private var selection: Tab

    /// Tabs in the bar, leading to trailing
    private let tabs: [PlatterTab<Tab>]

    /// Row above the tab row (nil = none)
    private let topRow: Row?

    /// Show the single collapsed row instead?
    private let isCollapsed: Bool

    /// Drop the tab row, leaving only the top row (e.g. while typing in a search row, so
    /// the field alone sits above the keyboard)
    private let hidesTabRow: Bool

    /// When does the platter draw its own glass?
    private let background: PlatterBackground

    /// Collapsed tab icon was touched -- the host sets `isCollapsed` to false here
    private let onExpand: () -> Void

    /// Expanded top row content for a row
    private let top: (Row) -> Top

    /// Collapsed row content for a row (beside the tab icon)
    private let compact: (Row) -> Compact

    /// Views trailing the tab bar (e.g. PlatterCircleButtons)
    private let accessories: Accessories

    // MARK: Properties (Private, Environment)

    @Environment(\.platterMetrics) private var metrics

    // MARK: Properties (Private, State)

    /// Shared by the expanded and collapsed rows (see `platterMatched(id:)`)
    @Namespace private var namespace

    /// Panel rows on screen, counting ones still animating out
    ///
    /// The top slot is clipped while any exist so a panel can't spill over the tab row
    /// as the platter resizes
    @State private var visiblePanelCount = 0

    /// Outgoing top row's height (incl. spacing below it), held until it finishes fading
    ///
    /// The platter shrinks from the top, so a removed row would ride down w/ it -- the top
    /// slot keeps this height until the row is gone, then shrinks
    @State private var outgoingTopRowHeight: CGFloat = 0

    /// Platter's height when last expanded; reported to the host
    @State private var expandedHeight: CGFloat = 0

    /// collapsedTabIcon's size -- grows to match the tab bar's icons on the way there
    @State private var tabIconScale = tabBarIconScale

    /// Who draws the selected tab's icon: collapsedTabIcon or the tab bar?
    @State private var tabIconHandover = TabIconHandover()

    // MARK: Properties (Private, Computed)

    /// Tab row only hides when there's a top row to keep
    private var isTabRowHidden: Bool {
        hidesTabRow && topRow != nil && !isCollapsed
    }

    private var showsBackground: Bool {
        switch background {
        case .automatic: isCollapsed || topRow != nil
        case .visible: true
        case .hidden: false
        }
    }

    /// Glass shape; also clips the platter's content
    private var platterShape: UnevenRoundedRectangle {
        let radii = PlatterCornerRadii(metrics: metrics,
                                       topRowStyle: topRow?.platterRowStyle,
                                       isCollapsed: isCollapsed,
                                       hidesTabRow: isTabRowHidden)
        return UnevenRoundedRectangle(topLeadingRadius: radii.top,
                                      bottomLeadingRadius: radii.bottom,
                                      bottomTrailingRadius: radii.bottom,
                                      topTrailingRadius: radii.top,
                                      style: .continuous)
    }

    /// Tab shown by the collapsed icon (first tab if the selection isn't in the bar)
    private var selectedTabItem: PlatterTab<Tab>? {
        tabs.first { $0.tab == selection } ?? tabs.first
    }

    // MARK: Init

    public init(selection: Binding<Tab>,
                tabs: [PlatterTab<Tab>],
                topRow: Row?,
                isCollapsed: Bool = false,
                hidesTabRow: Bool = false,
                background: PlatterBackground = .automatic,
                onExpand: @escaping () -> Void,
                @ViewBuilder top: @escaping (Row) -> Top,
                @ViewBuilder compact: @escaping (Row) -> Compact,
                @ViewBuilder accessories: () -> Accessories) {
        _selection = selection
        self.tabs = tabs
        self.topRow = topRow
        self.isCollapsed = isCollapsed
        self.hidesTabRow = hidesTabRow
        self.background = background
        self.onExpand = onExpand
        self.top = top
        self.compact = compact
        self.accessories = accessories()
    }

    // MARK: Views

    public var body: some View {
        // UITabBar draws its own UIKit glass and doesn't join
        // Platter's own background glass stays outside or the controls would merge into it
        GlassEffectContainer {
            VStack(spacing: 0) {
                topSlot

                if isCollapsed {
                    // opacity because controls may move between the rows via platterMatched(id:)
                    collapsedRow
                        .transition(.opacity)
                } else if !isTabRowHidden {
                    tabRow
                        .transition(.blurReplace)
                }
            }
            .overlay { collapsedTabIcon }
        }
        .onChange(of: isCollapsed, initial: true) { wasCollapsed, isCollapsed in
            moveTabIcon(from: wasCollapsed, to: isCollapsed)
        }
        .padding(metrics.padding)
        // Content never draws outside platter glass... same frame and shape as glass
        //   background so rows appearing mid-animation stay inside it as it grows/shrinks
        // Small outset leaves room for the tab bar lens and interactive glass to bulge
        .clipShape(platterShape.inset(by: -metrics.padding))
        .animation(.bouncy(duration: 0.35), value: isTabRowHidden)
        // Glass lives on a sibling background view, not on the content
        // Changing glass on an ancestor re-flows hosted UITabBar & causes selection pill jitter...
        .background {
            if showsBackground {
                Color.clear
                    .glassEffect(.regular, in: platterShape)
                    // take taps between the controls; on iOS 26 they'd reach the content behind
                    .contentShape(platterShape)
                    .onTapGesture {}
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
        .environment(\.platterNamespace, namespace)
        .padding(.horizontal, metrics.horizontalMargin)
        .padding(.bottom, metrics.bottomMargin)
        .animation(.bouncy(duration: 0.35), value: metrics.horizontalMargin)
        // Collapsed height is never reported: less scroll margin makes a scroll view at its end
        //   jump back up, which reads as scrolling up, expands the platter, and starts over
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            if !isCollapsed {
                expandedHeight = height
            }
        }
        .preference(key: PlatterExpandedHeightKey.self, value: expandedHeight)
    }

    // MARK: Views (Top Row)

    /// Always in the hierarchy so its height animates
    private var topSlot: some View {
        VStack(spacing: 0) {
            if !isCollapsed, let topRow {
                topRowView(topRow)
                    .padding(.bottom, isTabRowHidden ? 0 : metrics.rowSpacing)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                        outgoingTopRowHeight = $0
                    }
                    // runs after the removal transition -- row is already gone so empty
                    // slot can now shrink
                    .onDisappear {
                        withAnimation(.bouncy(duration: 0.35)) {
                            outgoingTopRowHeight = 0
                        }
                    }
            }
        }
        // only while removed for having no top row; collapsing moves controls to the collapsed
        // row instead so we shrink right away
        .frame(minHeight: topRow == nil && !isCollapsed ? outgoingTopRowHeight : 0, alignment: .top)
        .frame(maxWidth: .infinity, alignment: .top)
        .clipShape(TopSlotClip(isActive: topRow?.platterRowStyle.isPanel == true || visiblePanelCount > 0,
                               outset: metrics.padding))
    }

    /// Top row content, framed by its style
    @ViewBuilder
    private func topRowView(_ row: Row) -> some View {
        switch row.platterRowStyle {
        case .capsule(let height):
            // One capsule shared by consecutive capsule rows
            // Only the content swaps opacity, not blur, b/c controls may move to the collapsed
            //   row via platterMatched(id:) and shouldn't blur on the way
            ZStack {
                top(row)
                    .id(row)
                    .transition(.blurReplace)
            }
            .frame(height: height)
            .glassEffect(.regular.interactive(), in: Capsule(style: .continuous))
            .transition(UntouchableFadeTransition())
        case .bare(let height):
            top(row)
                .id(row)
                .frame(height: height)
                .transition(.blurReplace)
        case .panel:
            top(row)
                .id(row)
                // onDisappear runs after the removal transition so slot stays
                //   clipped until the panel has fully animated out
                .onAppear { visiblePanelCount += 1 }
                .onDisappear { visiblePanelCount -= 1 }
                .transition(.blurReplace)
        }
    }

    // MARK: Views (Tab Row)

    private var tabRow: some View {
        HStack(spacing: metrics.accessorySpacing) {
            // UITabBar draws capsule inset from its view
            // Pull the view out so capsule lines up w/ platter's inner edge
            PlatterTabBar(selection: $selection, tabs: tabs, handover: tabIconHandover)
                // Flexible width -- bar is the row's only compressible piece so wider
                //   margins should narrow it instead of overflowing the platter
                .frame(minWidth: metrics.tabBarWidth.lowerBound + 2 * metrics.tabBarCapsuleInset,
                       maxWidth: metrics.tabBarWidth.upperBound + 2 * metrics.tabBarCapsuleInset)
                .frame(height: metrics.tabRowHeight)
                .padding(.horizontal, -metrics.tabBarCapsuleInset)
                .offset(y: metrics.tabBarCapsuleOffset)
                .overlay { selectedTabAnchors }
                // without this, the Spacer splits the free width w/ it and it sits at its minimum
                .layoutPriority(1)

            Spacer(minLength: 0)

            accessories
        }
    }

    /// Invisible stand-ins over each tab bar item
    ///
    /// Selected one shares an ID w/ the collapsed row's icon placeholder; collapsedTabIcon follows
    /// whichever is on screen
    private var selectedTabAnchors: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, item in
                Color.clear
                    .frame(width: metrics.collapsedHeight, height: metrics.collapsedHeight)
                    .matchedGeometryEffect(id: item.tab == selection ? AnyHashable(TabIconID()) : AnyHashable(index),
                                           in: namespace)
                    .frame(maxWidth: .infinity)
            }
        }
        // UITabBar keeps its items this far in from the capsule's ends
        .padding(.horizontal, 8)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Views (Collapsed Row)

    private var collapsedRow: some View {
        HStack(spacing: 4) {
            // Holds collapsedTabIcon's place, and stands in for it in VoiceOver
            Color.clear
                .frame(width: metrics.collapsedHeight, height: metrics.collapsedHeight)
                .matchedGeometryEffect(id: AnyHashable(TabIconID()), in: namespace)
                .accessibilityElement()
                .accessibilityLabel(selectedTabItem?.title ?? "Tabs")
                .accessibilityHint("Shows tabs")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onExpand() }

            if let topRow {
                compact(topRow)
                    .id(topRow)
                    .transition(.blurReplace)
            } else {
                Spacer()
            }
        }
        .frame(height: metrics.collapsedHeight)
    }

    /// Current tab's icon; tapping it expands the platter
    ///
    /// Always in the hierarchy so it can travel between the collapsed row and its tab bar item;
    /// tabIconHandover has the bar hide its own copy meanwhile
    private var collapsedTabIcon: some View {
        // not a Button -- we need touch-down fire... Button fires on touch-up
        Image(systemName: selectedTabItem?.systemImage ?? "circle")
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(.tint)
            .frame(width: metrics.collapsedHeight, height: metrics.collapsedHeight)
            .contentShape(.circle)
            // collapsedRow's placeholder speaks for it
            .accessibilityHidden(true)
            // Expanding: lose the glass right away, or it covers the bar's selection on arrival
            .animation(.easeOut(duration: 0.12)) {
                $0.glassEffect(isCollapsed ? .regular.interactive() : .identity, in: .circle)
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in onExpand() })
            .scaleEffect(tabIconScale)
            // the bar's icon is already back when this fades, and gone when this appears
            .animation(tabIconHandover.isBarIconHidden ? nil : .easeOut(duration: 0.1)) {
                $0.opacity(tabIconHandover.isBarIconHidden ? 1 : 0)
            }
            .matchedGeometryEffect(id: AnyHashable(TabIconID()), in: namespace,
                                   properties: .position, isSource: false)
            .allowsHitTesting(isCollapsed)
    }

    // MARK: Functions (Private)

    /// Shows collapsedTabIcon until it has travelled to its tab bar item, then the bar's own icon
    private func moveTabIcon(from wasCollapsed: Bool, to isCollapsed: Bool) {
        tabIconHandover.tripCount += 1
        let trip = tabIconHandover.tripCount

        if isCollapsed {
            withAnimation(.easeOut(duration: 0.25)) {
                tabIconHandover.isBarIconHidden = true
                tabIconScale = 1
            }
        } else if wasCollapsed {
            withAnimation(.easeOut(duration: 0.25)) {
                tabIconScale = tabBarIconScale
            } completion: {
                // collapsed again before it arrived?
                guard trip == tabIconHandover.tripCount else { return }
                tabIconHandover.isBarIconHidden = false
            }
        }
    }
}

// MARK: Constants (Private)

/// Size of the tab bar's icons relative to collapsedTabIcon's (measured; UITabBar picks its own)
private let tabBarIconScale: CGFloat = 1.26

// MARK: Types (Private)

/// Platter -> host: how much room the expanded platter needs
struct PlatterExpandedHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// matchedGeometryEffect ID of the collapsed tab icon / selected tab bar item
private struct TabIconID: Hashable {}

/// Opacity fade; a departing view ignores touches
///
/// SwiftUI can keep a faded-out view that has its own glass around until the next layout change.
/// Its invisible buttons would still take taps meant for the row that replaced it
private struct UntouchableFadeTransition: Transition {

    // MARK: Views

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .allowsHitTesting(phase.isIdentity)
    }
}

/// Clips to rect when active (plus small outset so interactive glass can bulge on
/// press); otherwise draws everything
///
/// No animatable data... switching on/off takes effect at once instead of animating the
/// clip rect
private struct TopSlotClip: Shape {

    // MARK: Properties

    let isActive: Bool
    let outset: CGFloat

    // MARK: Functions (Implementations)

    nonisolated func path(in rect: CGRect) -> Path {
        let outset = isActive ? outset : 10_000
        return Path(rect.insetBy(dx: -outset, dy: -outset))
    }
}
