//
//  PlatterTabBar.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-17.
//

import SwiftUI
import UIKit

/// Plain UITabBar (no UITabBarController) -- platter will get system press/drag lens
/// at any width
///
/// A selection that isn't one of `tabs` shows no selected item
struct PlatterTabBar<Tab: Hashable>: UIViewRepresentable {

    // MARK: Properties

    @Binding var selection: Tab
    let tabs: [PlatterTab<Tab>]

    /// Says when to leave the selected tab's icon blank
    let handover: TabIconHandover

    // MARK: Functions (Implementations)

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, tabs: tabs)
    }

    func makeUIView(context: Context) -> UITabBar {
        let bar = UITabBar()
        bar.delegate = context.coordinator
        bar.items = Self.items(for: tabs)
        bar.selectedItem = item(for: selection, in: bar)
        updateIcons(in: bar)
        return bar
    }

    func updateUIView(_ bar: UITabBar, context: Context) {
        let coordinator = context.coordinator
        coordinator.selection = $selection

        // rebuild items only when the actual tabs change
        if coordinator.tabs.map(\.tab) != tabs.map(\.tab)
            || coordinator.tabs.map(\.systemImage) != tabs.map(\.systemImage) {
            coordinator.tabs = tabs
            bar.items = Self.items(for: tabs)
        }

        let item = item(for: selection, in: bar)
        if bar.selectedItem !== item {
            bar.selectedItem = item
        }
        updateIcons(in: bar)
    }

    // MARK: Functions (Private)

    /// One icon-only item per tab; tags are indexes into `tabs`
    private static func items(for tabs: [PlatterTab<Tab>]) -> [UITabBarItem] {
        tabs.enumerated().map { index, tab in
            let item = UITabBarItem(title: nil, image: UIImage(systemName: tab.systemImage), tag: index)
            item.accessibilityLabel = tab.title
            return item
        }
    }

    /// Blanks the selected item's icon, or puts it back
    private func updateIcons(in bar: UITabBar) {
        for item in bar.items ?? [] where tabs.indices.contains(item.tag) {
            let isBlank = handover.isBarIconHidden && item === bar.selectedItem
            let image = isBlank ? blankIcon : UIImage(systemName: tabs[item.tag].systemImage)
            if item.image != image {
                item.image = image
            }
        }
    }

    /// Bar item for a tab (nil if the tab isn't in the bar)
    private func item(for tab: Tab, in bar: UITabBar) -> UITabBarItem? {
        guard let index = tabs.firstIndex(where: { $0.tab == tab }) else { return nil }
        return bar.items?.first { $0.tag == index }
    }

    // MARK: Types

    /// Forwards bar's selection to SwiftUI binding
    final class Coordinator: NSObject, UITabBarDelegate {

        // MARK: Properties

        var selection: Binding<Tab>
        var tabs: [PlatterTab<Tab>]

        // MARK: Init

        init(selection: Binding<Tab>, tabs: [PlatterTab<Tab>]) {
            self.selection = selection
            self.tabs = tabs
        }

        // MARK: Functions (Delegate)

        /// default animation for the entire platter
        func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
            guard tabs.indices.contains(item.tag) else { return }
            withAnimation(.snappy(duration: 0.15)) {
                selection.wrappedValue = tabs[item.tag].tab
            }
        }
    }
}

// MARK: Types

/// Keeps the selected tab's icon from being drawn twice while Platter moves it between the
/// collapsed row and the tab bar
///
/// Tab bar that is animating out no longer gets new values from its parent
/// but still must react to changes in an observed object
@Observable
final class TabIconHandover {

    // MARK: Properties

    /// Platter is drawing the icon -- bar must leave it blank
    var isBarIconHidden = false

    /// Collapses/expands so far; tells an interrupted trip from current one
    @ObservationIgnored var tripCount = 0
}

// MARK: Constants (Private)

/// Takes an icon's place w/o drawing anything (nil image drops item's icon view)
private let blankIcon = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { _ in }
