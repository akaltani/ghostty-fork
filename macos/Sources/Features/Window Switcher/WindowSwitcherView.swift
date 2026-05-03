import SwiftUI

/// A palette of colors assigned to window groups for visual distinction.
private let windowColors: [Color] = [
    .blue, .purple, .pink, .orange, .green, .teal, .red, .yellow, .mint, .cyan,
]

/// A group representing one window and its surfaces (splits).
struct WindowSwitcherGroup: Identifiable {
    let id = UUID()
    /// The window title.
    let windowTitle: String
    /// Number of tabs in the window's tab group.
    let tabCount: Int
    /// Whether this is the currently focused (key) window.
    let isCurrentWindow: Bool
    /// The surfaces in this window. One entry if unsplit, multiple if split.
    let surfaces: [WindowSwitcherSurface]
}

/// A single surface (split pane) within a window.
struct WindowSwitcherSurface: Identifiable {
    let id = UUID()
    /// The surface view, used for switching.
    let surfaceView: Ghostty.SurfaceView
    /// The display title for this surface.
    let title: String
    /// The abbreviated working directory, if available.
    let pwd: String?
    /// Whether this surface is the focused one in its window.
    let isFocused: Bool
}

/// An overlay view that lists all open Ghostty windows for quick switching.
struct WindowSwitcherView: View {
    let groups: [WindowSwitcherGroup]
    @Binding var hoveredSurfaceUUID: UUID?
    var selectedFlatIndex: Int?
    var backgroundColor: Color

    /// Flat list of all selectable surfaces across all groups, for index-based navigation.
    var flatSurfaces: [(groupIndex: Int, surfaceIndex: Int, surface: WindowSwitcherSurface)] {
        var result: [(Int, Int, WindowSwitcherSurface)] = []
        for (gi, group) in groups.enumerated() {
            for (si, surface) in group.surfaces.enumerated() {
                result.append((gi, si, surface))
            }
        }
        return result
    }

    var body: some View {
        let scheme: ColorScheme = if OSColor(backgroundColor).isLightColor {
            .light
        } else {
            .dark
        }

        GeometryReader { geometry in
            VStack {
                Spacer().frame(height: geometry.size.height * 0.12)

                VStack(alignment: .leading, spacing: 0) {
                    // Header
                    HStack(spacing: 6) {
                        Image(systemName: "macwindow.on.rectangle")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.tertiary)
                        Text("Switch Window")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(groups.count) window\(groups.count == 1 ? "" : "s")")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                    .padding(.bottom, 8)

                    Divider().opacity(0.5)

                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 2) {
                                ForEach(Array(groups.enumerated()), id: \.1.id) { groupIndex, group in
                                    let color = windowColors[groupIndex % windowColors.count]

                                    if groupIndex > 0 {
                                        Divider()
                                            .opacity(0.3)
                                            .padding(.vertical, 4)
                                            .padding(.horizontal, 8)
                                    }

                                    if group.surfaces.count == 1 {
                                        // Single surface: flat row with color accent.
                                        let surface = group.surfaces[0]
                                        let flatIdx = flatIndex(for: surface)
                                        WindowSwitcherSingleRow(
                                            color: color,
                                            title: group.windowTitle,
                                            pwd: surface.pwd,
                                            tabCount: group.tabCount,
                                            isCurrentWindow: group.isCurrentWindow,
                                            isHovered: hoveredSurfaceUUID == surface.surfaceView.uuid,
                                            isSelected: selectedFlatIndex == flatIdx
                                        )
                                        .id(surface.id)
                                        .onHover { hovering in
                                            hoveredSurfaceUUID = hovering ? surface.surfaceView.uuid : nil
                                        }
                                    } else {
                                        // Multiple surfaces: group header + indented split rows.
                                        WindowSwitcherGroupHeader(
                                            color: color,
                                            title: group.windowTitle,
                                            tabCount: group.tabCount,
                                            splitCount: group.surfaces.count,
                                            isCurrentWindow: group.isCurrentWindow
                                        )

                                        ForEach(group.surfaces) { surface in
                                            let flatIdx = flatIndex(for: surface)
                                            WindowSwitcherSplitRow(
                                                color: color,
                                                title: surface.title,
                                                pwd: surface.pwd,
                                                isFocused: surface.isFocused,
                                                isHovered: hoveredSurfaceUUID == surface.surfaceView.uuid,
                                                isSelected: selectedFlatIndex == flatIdx
                                            )
                                            .id(surface.id)
                                            .onHover { hovering in
                                                hoveredSurfaceUUID = hovering ? surface.surfaceView.uuid : nil
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(8)
                        }
                        .frame(maxHeight: 320)
                        .onChange(of: selectedFlatIndex) { newValue in
                            guard let idx = newValue, idx >= 0, idx < flatSurfaces.count else { return }
                            withAnimation(.easeOut(duration: 0.15)) {
                                proxy.scrollTo(flatSurfaces[idx].surface.id, anchor: .center)
                            }
                        }
                    }
                }
                .frame(maxWidth: 480)
                .background(
                    ZStack {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                        Rectangle()
                            .fill(backgroundColor)
                            .blendMode(.color)
                    }
                        .compositingGroup()
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(nsColor: .tertiaryLabelColor).opacity(0.5))
                )
                .shadow(color: .black.opacity(0.25), radius: 40, x: 0, y: 16)
                .allowsHitTesting(true)

                Spacer()
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
        }
        .environment(\.colorScheme, scheme)
    }

    private func flatIndex(for surface: WindowSwitcherSurface) -> Int? {
        flatSurfaces.firstIndex(where: { $0.surface.id == surface.id })
    }
}

// MARK: - Single Window Row (no splits)

private struct WindowSwitcherSingleRow: View {
    let color: Color
    let title: String
    let pwd: String?
    let tabCount: Int
    let isCurrentWindow: Bool
    let isHovered: Bool
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 0) {
            // Color accent bar
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 3, height: 28)
                .padding(.trailing, 10)

            Image(systemName: "macwindow")
                .foregroundStyle(color)
                .font(.system(size: 14, weight: .medium))
                .frame(width: 20)
                .padding(.trailing, 6)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(title)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    if isCurrentWindow {
                        Text("current")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(color)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                Capsule().fill(color.opacity(0.15))
                            )
                    }
                }

                if let pwd {
                    HStack(spacing: 3) {
                        Image(systemName: "folder")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                        Text(pwd)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            if tabCount > 1 {
                Label("\(tabCount)", systemImage: "square.on.square")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(highlightColor)
        )
    }

    private var highlightColor: Color {
        if isSelected { return color.opacity(0.2) }
        if isHovered { return color.opacity(0.12) }
        return .clear
    }
}

// MARK: - Group Header (for split windows)

private struct WindowSwitcherGroupHeader: View {
    let color: Color
    let title: String
    let tabCount: Int
    let splitCount: Int
    let isCurrentWindow: Bool

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 3, height: 20)
                .padding(.trailing, 10)

            Image(systemName: "macwindow")
                .foregroundStyle(color)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 20)
                .padding(.trailing, 6)

            Text(title)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)

            if isCurrentWindow {
                Text("current")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        Capsule().fill(color.opacity(0.15))
                    )
                    .padding(.leading, 4)
            }

            Spacer()

            HStack(spacing: 8) {
                if tabCount > 1 {
                    Label("\(tabCount)", systemImage: "square.on.square")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Label("\(splitCount)", systemImage: "rectangle.split.2x1")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}

// MARK: - Split Surface Row

private struct WindowSwitcherSplitRow: View {
    let color: Color
    let title: String
    let pwd: String?
    let isFocused: Bool
    let isHovered: Bool
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 0) {
            // Indent + connecting line
            Rectangle()
                .fill(color.opacity(0.3))
                .frame(width: 1, height: 24)
                .padding(.leading, 14)
                .padding(.trailing, 12)

            Image(systemName: "terminal")
                .foregroundColor(isFocused ? color : .secondary.opacity(0.5))
                .font(.system(size: 11, weight: .medium))
                .frame(width: 18)
                .padding(.trailing, 6)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 12))
                        .fontWeight(isFocused ? .medium : .regular)
                        .lineLimit(1)

                    if isFocused {
                        Circle()
                            .fill(color)
                            .frame(width: 5, height: 5)
                    }
                }

                if let pwd {
                    HStack(spacing: 3) {
                        Image(systemName: "folder")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                        Text(pwd)
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(highlightColor)
        )
    }

    private var highlightColor: Color {
        if isSelected { return color.opacity(0.2) }
        if isHovered { return color.opacity(0.12) }
        return .clear
    }
}
