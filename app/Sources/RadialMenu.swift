import SwiftUI
import UIKit

/// 扇形/环形快捷菜单：点中间的按钮展开，或按住中间拖动直接从中心划向某个入口松手即启动。
struct RadialMenu: View {
    @Binding var isOpen: Bool
    let items: [AppShortcut]
    let onSelect: (AppShortcut) -> Void

    @State private var highlightedID: UUID?

    private let menuSize: CGFloat = 320
    private let radius: CGFloat = 122
    private let itemSize: CGFloat = 68
    private let centerSize: CGFloat = 72

    private var center: CGPoint {
        CGPoint(x: menuSize / 2, y: menuSize / 2)
    }

    var body: some View {
        ZStack {
            ring
            itemsLayer
            centerButton
        }
        .frame(width: menuSize, height: menuSize)
        .coordinateSpace(name: "radialMenu")
        .contentShape(Rectangle())
        .gesture(steeringGesture)
        .animation(.spring(response: 0.34, dampingFraction: 0.74), value: isOpen)
    }

    // MARK: - Pieces

    private var ring: some View {
        Circle()
            .stroke(
                Color.secondary.opacity(isOpen ? 0.35 : 0.0),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 8])
            )
            .frame(width: radius * 2 + itemSize * 0.4, height: radius * 2 + itemSize * 0.4)
            .animation(.easeOut(duration: 0.2), value: isOpen)
    }

    @ViewBuilder private var itemsLayer: some View {
        if isOpen {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                itemButton(item, index: index)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
    }

    private var centerButton: some View {
        Button(action: toggle) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.10, green: 0.34, blue: 0.90),
                                     Color(red: 0.38, green: 0.22, blue: 0.84)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: centerSize, height: centerSize)
                Circle()
                    .fill(Color.white)
                    .frame(width: 46, height: 46)
                Image(systemName: "circle.grid.3x3.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(Color(red: 0.16, green: 0.36, blue: 0.86))
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
        }
        .buttonStyle(.plain)
        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 6)
        .accessibilityLabel(isOpen ? "收起快捷菜单" : "展开快捷菜单")
    }

    private func itemButton(_ item: AppShortcut, index: Int) -> some View {
        let angle = angleFor(index: index)
        let isHighlighted = highlightedID == item.id
        return Button(action: { select(item) }) {
            ZStack {
                Circle().fill(.thinMaterial)
                if isHighlighted {
                    Circle().fill(Color.accentColor)
                }
                VStack(spacing: 3) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 19, weight: .medium))
                    Text(item.name)
                        .font(.caption2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 4)
                .foregroundColor(isHighlighted ? Color.white : Color.primary)
            }
            .frame(width: itemSize, height: itemSize)
            .scaleEffect(isHighlighted ? 1.16 : (index % 2 == 0 ? 1.0 : 0.94))
            .shadow(color: Color.black.opacity(0.15), radius: 6, x: 0, y: 3)
            .animation(.spring(response: 0.24, dampingFraction: 0.7), value: isHighlighted)
        }
        .buttonStyle(.plain)
        .offset(x: cos(angle) * radius, y: sin(angle) * radius)
        .accessibilityLabel(item.name)
    }

    // MARK: - Gesture

    private var steeringGesture: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("radialMenu"))
            .onChanged { value in
                if !isOpen {
                    let start = value.startLocation
                    let startedAtCenter = hypot(start.x - center.x, start.y - center.y) < 72
                    guard startedAtCenter else { return }
                    openMenu()
                }
                updateHighlight(at: value.location)
            }
            .onEnded { value in
                guard isOpen else { return }
                if highlightedID == nil, hypot(value.translation.width, value.translation.height) < 12 {
                    return
                }
                updateHighlight(at: value.location)
                if let id = highlightedID, let item = items.first(where: { $0.id == id }) {
                    select(item)
                } else {
                    closeMenu()
                }
            }
    }

    // MARK: - Geometry

    private func angleFor(index: Int) -> Double {
        let count = max(items.count, 1)
        return -Double.pi / 2 + Double(index) * 2 * Double.pi / Double(count)
    }

    private func nearestIndex(to location: CGPoint) -> Int? {
        guard !items.isEmpty else { return nil }
        let dx = Double(location.x - center.x)
        let dy = Double(location.y - center.y)
        guard hypot(dx, dy) >= 34 else { return nil }
        let angle = atan2(dy, dx)
        let step = 2 * Double.pi / Double(items.count)
        var best = 0
        var bestDiff = Double.greatestFiniteMagnitude
        for index in 0..<items.count {
            let itemAngle = -Double.pi / 2 + step * Double(index)
            var diff = abs(angle - itemAngle)
            if diff > Double.pi { diff = 2 * Double.pi - diff }
            if diff < bestDiff {
                bestDiff = diff
                best = index
            }
        }
        return best
    }

    private func updateHighlight(at location: CGPoint) {
        let newID = nearestIndex(to: location).map { items[$0].id }
        guard newID != highlightedID else { return }
        highlightedID = newID
        if newID != nil {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    // MARK: - Actions

    private func toggle() {
        if isOpen { closeMenu() } else { openMenu() }
    }

    private func openMenu() {
        guard !isOpen else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.74)) {
            isOpen = true
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func closeMenu() {
        highlightedID = nil
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isOpen = false
        }
    }

    private func select(_ item: AppShortcut) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        highlightedID = nil
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isOpen = false
        }
        onSelect(item)
    }
}
