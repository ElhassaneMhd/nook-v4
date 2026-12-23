// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import SwiftUI

/// Orbit: a hairline ring with the pages as small orbs. A light arc slides to
/// the page the pointer points at, and that orb lifts and takes the light.
struct HaloRingView: View {
    @ObservedObject var model: HaloModel
    @ObservedObject private var l10n = L10n.shared

    private static let light = Color(red: 0.72, green: 0.84, blue: 0.97)
    private static let motion = Animation.spring(response: 0.26, dampingFraction: 0.78)

    var body: some View {
        let geometry = model.geometry
        let strings = FeatureStrings.halo(l10n.language)
        ZStack {
            backdrop
            Circle()
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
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
        .environment(\.colorScheme, .dark)
    }

    /// Orbs start close to the center and drift out to the orbit as it opens.
    private func spread(_ point: CGPoint) -> CGSize {
        let factor: CGFloat = model.visible ? 1 : 0.55
        return CGSize(width: point.x * factor, height: point.y * factor)
    }

    private var backdrop: some View {
        Circle()
            .fill(Color.black.opacity(0.8))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
            .frame(width: HaloLayout.backdrop, height: HaloLayout.backdrop)
            .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
            .onTapGesture { model.onDismiss?() }
    }

    private func arc(sweep: Double) -> some View {
        let span = max(0, min(sweep * 0.9, 120))
        return Circle()
            .trim(from: 0, to: span / 360)
            .stroke(Self.light, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .rotationEffect(.degrees(-90 - span / 2))
            .frame(width: HaloLayout.radius * 2, height: HaloLayout.radius * 2)
            .shadow(color: Self.light.opacity(0.75), radius: 6)
            .rotationEffect(.degrees(model.arcAngle))
            .opacity(model.hovered == nil ? 0 : 1)
            .allowsHitTesting(false)
    }

    private func orb(_ module: NotchModule, selected: Bool) -> some View {
        ZStack {
            Circle()
                .fill(Color(white: selected ? 0.17 : 0.09))
                .overlay(Circle().strokeBorder(selected ? Self.light.opacity(0.9) : Color.white.opacity(0.14),
                                               lineWidth: 1))
            Image(systemName: module.symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(selected ? Self.light : Color.white.opacity(0.82))
        }
        .frame(width: HaloLayout.orb, height: HaloLayout.orb)
        .scaleEffect(selected ? 1.28 : 1)
        .shadow(color: selected ? Self.light.opacity(0.55) : .clear, radius: 8)
        .contentShape(Circle())
    }

    private func label(_ strings: HaloStrings) -> some View {
        let module = model.hovered.flatMap { model.items.indices.contains($0) ? model.items[$0] : nil }
        return VStack(spacing: 3) {
            Text(module?.title(l10n.language) ?? strings.title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            if module != nil {
                Text(model.sticky ? strings.click : strings.release)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
        }
        .multilineTextAlignment(.center)
        .frame(width: HaloLayout.radius * 2 - HaloLayout.orb * 2)
        .allowsHitTesting(false)
    }
}
