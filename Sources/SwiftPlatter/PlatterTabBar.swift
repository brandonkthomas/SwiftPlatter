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

    // MARK: Functions (Implementations)

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, tabs: tabs)
    }

    func makeUIView(context: Context) -> UITabBar {
        let bar = UITabBar()
        bar.delegate = context.coordinator
        bar.items = Self.items(for: tabs)
        bar.selectedItem = item(for: selection, in: bar)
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
