<div align="center">
  <h3 align="center">SwiftPlatter</h3>

  <p align="center">
    Liquid Glass bottom platter for SwiftUI. Tab bar, buttons, and a top row that morphs between states.
    <br />
    <br />
    <a href="https://swift.org"><img alt="Swift" src="https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white"></a>
    <a href="https://developer.apple.com/swiftui/"><img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-F05138?logo=swift&logoColor=white"></a>
  </p>
</div>

## Highlights

#### One Platter
A single glass element holds the tab bar, trailing buttons, and an optional row above them. Rows swap in place instead of stacking sheets over the tab bar.

#### System Tab Bar
The tab bar is a real `UITabBar`, so it keeps the system press-and-drag lens at any width. It narrows when the platter does.

#### Top Rows
`.capsule` wraps a row in a glass capsule (consecutive capsule rows share it), `.bare` draws it as-is, and `.panel` fits taller content like a player.

#### Collapse on Scroll
Scrolling down collapses the platter to the current tab and a compact row. Scrolling up, reaching the top, or touching the tab icon expands it. Controls marked with `.platterMatched(id:)` move between the two layouts.

#### Concentric Corners
Corner radii follow whatever sits in each corner, and content stays inside the glass while it grows or shrinks.

#### Scrolls Clear
`.platter { }` extends the content's bottom safe area up to the platter, the way a system tab bar does. Lists scroll clear of it and centered content stays centered, including in pushed views, with no per-screen padding.

## Screenshots

<div align="center">
    <img src="Public/Screenshots/swiftplatter-light.png" alt="Music library with a now-playing capsule above the tab bar in light mode" width="300">
    <img src="Public/Screenshots/swiftplatter-dark.png" alt="Bible reader with verse actions above the tab bar in dark mode" width="300">
</div>

## Usage

Add the package in Xcode (File › Add Package Dependencies…), then `import SwiftPlatter`. It is SwiftUI and UIKit only, with no dependencies.

Describe your top rows:

```swift
enum TopRow: PlatterRow {
    case picker, player

    var platterRowStyle: PlatterRowStyle {
        switch self {
        case .picker: .capsule()
        case .player: .panel
        }
    }
}
```

Host the platter:

```swift
ContentView()
    .platter {
        Platter(selection: $tab,
                tabs: [PlatterTab(.home, title: "Home", systemImage: "house"),
                       PlatterTab(.saved, title: "Saved", systemImage: "bookmark")],
                topRow: isPlaying ? .player : .picker,
                isCollapsed: isCollapsed,
                onExpand: { withAnimation { isCollapsed = false } }) { row in
            switch row {
            case .picker: PickerRow()
            case .player: PlayerPanel()
            }
        } compact: { row in
            switch row {
            case .picker: PickerRow(compact: true)
            case .player: PlayerCompactRow()
            }
        } accessories: {
            PlatterCircleButton("Search", systemImage: "magnifyingglass") { tab = .search }
        }
    }
```

Collapse on scroll:

```swift
ScrollView { ... }
    .platterCollapsesOnScroll($isCollapsed)
```

Customize sizes and spacing:

```swift
var metrics = PlatterMetrics()
metrics.horizontalMargin = 20       // gap to the screen edges
metrics.tabBarWidth = 160...220

ContentView()
    .platter { ... }
    .platterMetrics(metrics)
```

Requires iOS 26. Tab bar alignment (`tabBarCapsuleInset`, `tabBarCapsuleOffset`) was measured on iOS 27.2.
