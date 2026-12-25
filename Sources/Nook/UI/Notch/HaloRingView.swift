// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import SwiftUI

/// Orbit: a hairline ring with the pages as small orbs. A light arc slides to
/// the page the pointer points at, and that orb lifts and takes the light.
struct HaloRingView: View {
    @ObservedObject var model: HaloModel
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.notchStyle) private var styleRaw = NotchStyle.fallback.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var style: NotchStyle { NotchStyle.sanitized(styleRaw) }
    /// The arc and the chosen orb: a soft blue on the dark ring, the style's
    /// own accent on the pale ones.
    private var light: Color {
        switch style {
        case .dark: return Color(red: 0.72, green: 0.84, blue: 0.97)
        default: return Color(notch: style.accent)
        }
    }
    private var ink: Color { Color(notch: style.ink) }
    private static let motion = Animation.spring(response: 0.26, dampingFraction: 0.78)

    var body: some View {
        let geometry = model.geometry
        let strings = FeatureStrings.halo(l10n.language)
        ZStack {
            backdrop
            Circle()
                .stroke(ink.opacity(0.16), lineWidth: 1)
                .frame(width: HaloLayout.radius * 2, height: HaloLayout.radius * 2)
            arc(sweep: geometry.sweep)
            ForEach(Array(model.items.enumerated()), id: \.element) { index, module in
                orb(module, selected: model.hovered == index)
                    .offset(spread(geometry.position(of: index)))
                    .onTapGesture { model.onActivate?(index) }
            }
            label(strings)
        }
        .frame(width: HaloLayout.panel, height: HaloLayout.panel)
        .scaleEffect(model.visible ? 1 : 0.88)
        .opacity(model.visible ? 1 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.82), value: model.visible)
        .animation(Self.motion, value: model.hovered)
        .animation(Self.motion, value: model.arcAngle)
        .environment(\.colorScheme, style.isLight ? .light : .dark)
    }

    /// Orbs start close to the center and drift out to the orbit as it opens.
    private func spread(_ point: CGPoint) -> CGSize {
        let factor: CGFloat = model.visible ? 1 : 0.55
        return CGSize(width: point.x * factor, height: point.y * factor)
    }

    private var backdrop: some View {
        ZStack {
            if style.usesGlass, !reduceTransparency {
                Circle().fill(.ultraThinMaterial)
                Circle().fill(Color.black.opacity(0.32))
                Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.08), .white.opacity(0.35)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing),
                                      lineWidth: 1.2)
            } else {
                Circle().fill(style.paintsSurface ? Color(notch: style.surface).opacity(0.97) : Color.black.opacity(0.8))
                Circle().strokeBorder(ink.opacity(0.08), lineWidth: 1)
            }
        }
            .frame(width: HaloLayout.backdrop, height: HaloLayout.backdrop)
            .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
            .onTapGesture { model.onDismiss?() }
    }

    private func arc(sweep: Double) -> some View {
        let span = max(0, min(sweep * 0.9, 120))
        return Circle()
            .trim(from: 0, to: span / 360)
            .stroke(light, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .rotationEffect(.degrees(-90 - span / 2))
            .frame(width: HaloLayout.radius * 2, height: HaloLayout.radius * 2)
            .shadow(color: light.opacity(0.75), radius: 6)
            .rotationEffect(.degrees(model.arcAngle))
            .opacity(model.hovered == nil ? 0 : 1)
            .allowsHitTesting(false)
    }

    private func orb(_ module: NotchModule, selected: Bool) -> some View {
        ZStack {
            // Solid, so the arc passes behind the chosen orb.
            if style.isLight { Circle().fill(Color(notch: style.surface)) }
            Circle()
                .fill(style.isLight ? ink.opacity(selected ? 0.1 : 0.05) : Color(white: selected ? 0.17 : 0.09))
                .overlay(Circle().strokeBorder(selected ? light.opacity(0.9) : ink.opacity(0.14),
                                               lineWidth: 1))
            Image(systemName: module.symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(selected ? light : ink.opacity(0.82))
        }
        .frame(width: HaloLayout.orb, height: HaloLayout.orb)
        .scaleEffect(selected ? 1.28 : 1)
        .shadow(color: selected ? light.opacity(0.55) : .clear, radius: 8)
        .contentShape(Circle())
    }

    private func label(_ strings: HaloStrings) -> some View {
        let module = model.hovered.flatMap { model.items.indices.contains($0) ? model.items[$0] : nil }
        return VStack(spacing: 3) {
            Text(module?.title(l10n.language) ?? strings.title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(ink)
            if module != nil {
                Text(model.sticky ? strings.click : strings.release)
                    .font(.system(size: 11))
                    .foregroundStyle(ink.opacity(0.55))
            }
        }
        .multilineTextAlignment(.center)
        .frame(width: HaloLayout.radius * 2 - HaloLayout.orb * 2)
        .allowsHitTesting(false)
    }
}
