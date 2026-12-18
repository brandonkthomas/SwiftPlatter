//
//  PlatterHost.swift
//  SwiftPlatter
//
//  Created by Brandon Thomas on 2026-12-18.
//

import SwiftUI
import UIKit

/// Overlays the platter on its content and keeps the content's bottom safe area above it
struct PlatterHost<Content: View, P: View>: View {

    // MARK: Properties

    let content: Content
    let platter: P

    // MARK: Properties (Private, State)

    /// Platter's height while expanded
    @State private var expandedHeight: CGFloat = 0

    /// Platter's bottom edge (global coordinates); moves up with the keyboard
    @State private var platterMaxY: CGFloat?

    // MARK: Views

    var body: some View {
        PlatterContentContainer(content: content,
                                platterMinY: platterMaxY.map { $0 - expandedHeight })
            .ignoresSafeArea()
            .overlay(alignment: .bottom) {
                platter
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: {
                        platterMaxY = $0
                    }
                    .onPreferenceChange(PlatterExpandedHeightKey.self) {
                        expandedHeight = $0
                    }
            }
    }
}

/// Gives the content its own view controller so the platter can extend its safe area
///
/// `additionalSafeAreaInsets` is how UITabBarController makes room for a tab bar. Unlike SwiftUI's
/// `safeAreaInset`, it reaches views pushed in a NavigationStack
private struct PlatterContentContainer<Content: View>: UIViewControllerRepresentable {

    // MARK: Properties

    let content: Content

    /// Top edge of the expanded platter (global coordinates; nil until laid out)
    let platterMinY: CGFloat?

    // MARK: Functions (Implementations)

    func makeUIViewController(context: Context) -> PlatterContentController<Content> {
        let controller = PlatterContentController(
            rootView: PlatterHostedContent(content: content, environment: context.environment))
        controller.view.backgroundColor = .clear
        // keyboard: the platter rides on top of it, and platterMinY already accounts for that
        controller.safeAreaRegions = .container
        controller.platterMinY = platterMinY
        return controller
    }

    func updateUIViewController(_ controller: PlatterContentController<Content>, context: Context) {
        controller.rootView = PlatterHostedContent(content: content, environment: context.environment)
        controller.platterMinY = platterMinY
    }
}

/// A hosting controller starts with an empty environment; hand it the host's
struct PlatterHostedContent<Content: View>: View {

    // MARK: Properties

    let content: Content
    let environment: EnvironmentValues

    // MARK: Properties (Private, Environment)

    /// This hosting controller's own value, kept up to date by the system
    @Environment(\.accessibilityEnabled) private var accessibilityEnabled

    // MARK: Views

    var body: some View {
        content
            // the host's copy can be out of date (VoiceOver turned on later), which would hide all
            //   content from accessibility
            .environment(\.accessibilityEnabled, accessibilityEnabled)
            .environment(\.self, environment)
    }
}

/// Extends its bottom safe area up to the platter's top edge
final class PlatterContentController<Content: View>: UIHostingController<PlatterHostedContent<Content>> {

    // MARK: Properties

    var platterMinY: CGFloat? {
        didSet {
            if platterMinY != oldValue { updateSafeArea() }
        }
    }

    // MARK: Functions (Lifecycle)

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateSafeArea()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateSafeArea()
    }

    // MARK: Functions (Private)

    private func updateSafeArea() {
        guard let platterMinY, let window = view.window else { return }

        let covered = view.convert(view.bounds, to: window).maxY - platterMinY
        // what the screen already reserves without us (home indicator)
        let systemInset = view.safeAreaInsets.bottom - additionalSafeAreaInsets.bottom
        let additional = max(covered - systemInset, 0)

        if abs(additionalSafeAreaInsets.bottom - additional) > 0.5 {
            additionalSafeAreaInsets.bottom = additional
        }
    }
}
