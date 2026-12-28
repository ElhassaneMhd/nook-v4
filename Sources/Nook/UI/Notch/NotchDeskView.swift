// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import SwiftUI

extension NotchDesk {
    /// Turning a feature off uninstalls it, so nothing of it stays loaded; its
    /// settings wait for the next time.
    @MainActor static func set(_ feature: AppFeature, on: Bool) {
        let runtime = FeatureRuntime.shared
        guard on else { runtime.setAvailable([feature], false); return }
        runtime.setAvailable([feature], true)
        if feature.isAvailable, !isOn(feature), let key = feature.enabledKeys.first {
            UserDefaults.standard.set(true, forKey: key)
            runtime.sync([feature])
        }
    }
}

/// One page of the Desk room.
struct NotchDeskView: View {
    let page: NotchModule
    let size: CGSize
    @ObservedObject private var runtime = FeatureRuntime.shared
    @ObservedObject private var permissions = Permissions.shared
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.notchStyle) private var styleRaw = NotchStyle.fallback.rawValue

    private var accent: Color { Color(notch: NotchRoom.desk.accent(NotchStyle.sanitized(styleRaw))) }

    var body: some View {
        VStack(alignment: .leading, spacing: NotchDesk.layoutsSpacing) {
            if page == .windows { NotchDeskLayouts(accent: accent) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: NotchDesk.columnSpacing),
                                     count: NotchDesk.columns(width: size.width)),
                      spacing: NotchDesk.rowSpacing) {
                ForEach(NotchDesk.features(page), id: \.self) { feature in
                    NotchDeskRow(feature: feature, accent: accent,
                                 missing: NotchDesk.missing(feature, accessibility: permissions.accessibility,
                                                            screenRecording: permissions.screenRecording))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct NotchDeskRow: View {
    let feature: AppFeature
    let accent: Color
    let missing: AppPermission?
    @ObservedObject private var l10n = L10n.shared

    private var title: String { feature.hubTitle(l10n.s, hub: FeatureStrings.hub(l10n.language)) }
    private var caption: String { feature.hubDescription(FeatureStrings.hub(l10n.language)) }
    private var isOn: Bool { NotchDesk.isOn(feature) }

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: feature.symbolName)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isOn ? accent : .primary.opacity(0.45))
                .frame(width: 20)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(.primary.opacity(0.95))
                if let missing { permission(missing) } else {
                    Text(caption).font(.system(size: 11)).foregroundStyle(.primary.opacity(0.55))
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .help(caption)
            Spacer(minLength: 4)
            if isOn {
                NotchIconButton(symbol: "gearshape", title: l10n.s.menuSettings) { openSettings() }
                    .modifier(NotchPointingHand())
            }
            Toggle(title, isOn: Binding(get: { isOn }, set: { NotchDesk.set(feature, on: $0) }))
                .labelsHidden()
                .toggleStyle(NotchDeskSwitchStyle(accent: accent))
                .modifier(NotchPointingHand())
        }
        .frame(height: NotchDesk.rowHeight)
        .overlay(alignment: .bottom) { Rectangle().fill(.primary.opacity(0.08)).frame(height: 1) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notch.desk.\(feature.rawValue)")
    }

    private func permission(_ permission: AppPermission) -> some View {
        let name = permission == .screenRecording ? l10n.s.permissionScreenRecording : l10n.s.permissionAccessibility
        return Button {
            if permission == .screenRecording {
                Permissions.shared.requestScreenRecording()
                Permissions.shared.openScreenRecordingSettings()
            } else {
                Permissions.shared.requestAccessibility()
                Permissions.shared.openAccessibilitySettings()
            }
        } label: {
            Text("\(l10n.s.permissionRequired): \(name)")
                .font(.system(size: 11, weight: .medium)).foregroundStyle(.orange).underline()
        }
        .buttonStyle(.plain)
        .modifier(NotchPointingHand())
    }

    private func openSettings() {
        NotchService.shared.perform {
            SettingsRouter.shared.request(feature.settingsDestination)
            (NSApp.delegate as? AppDelegate)?.openSettingsWindow()
        }
    }
}

/// The system switch turns grey in a window that is not key, which the island
/// rarely is, so on and off would look alike.
private struct NotchDeskSwitchStyle: ToggleStyle {
    let accent: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            Capsule()
                .fill(configuration.isOn ? AnyShapeStyle(accent) : AnyShapeStyle(.primary.opacity(0.18)))
                .frame(width: 34, height: 20)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 1, y: 0.5).padding(2)
                }
                .contentShape(Capsule())
                .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

/// Small screens that show where the front window would go. A click moves it.
private struct NotchDeskLayouts: View {
    let accent: Color
    @ObservedObject private var layout = WindowLayoutService.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview

    private var text: WindowLayoutFeatureStrings { FeatureStrings.windowLayout(l10n.language) }
    private var ready: Bool { AppFeature.windowLayout.isAvailable }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            ForEach(NotchDesk.layouts) { action in
                let title = action.title(text)
                Button { layout.apply(action) } label: {
                    VStack(spacing: 6) {
                        NotchDeskLayoutPicture(action: action, accent: accent)
                        Text(title).font(.system(size: 10.5)).foregroundStyle(.primary.opacity(0.62)).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: NotchDesk.layoutsHeight, alignment: .top)
                    .contentShape(Rectangle())
                }
                .buttonStyle(NotchButtonStyle(cornerRadius: 10, lifts: false, highlights: false))
                .modifier(NotchPointingHand())
                .help(ready ? title : AppFeature.windowLayout.enableReason(l10n))
                .accessibilityLabel(title)
            }
        }
        .disabled(!ready || preview)
        .notchBand(trailing: { message })
    }

    /// Why the last click moved nothing.
    @ViewBuilder private var message: some View {
        if ready, case .failure(let error) = layout.lastResult {
            Text(reason(error)).font(.system(size: 11)).foregroundStyle(.orange).lineLimit(1).frame(maxWidth: 260, alignment: .trailing)
                .help(reason(error))
        }
    }

    private func reason(_ error: WindowLayoutError) -> String {
        switch error {
        case .missingAccessibility: return text.missingPermission
        case .appAccessDenied(let name): return "\(name) · \(l10n.s.permissionRequired)"
        case .noWindow: return text.noWindow
        case .noRestore: return text.noRestore
        case .failed: return text.failed
        }
    }
}

private struct NotchDeskLayoutPicture: View {
    let action: WindowLayoutAction
    let accent: Color
    static let screen = CGSize(width: 66, height: 42)

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.primary.opacity(0.09))
            if action == .restore {
                Image(systemName: action.symbolName).font(.system(size: 14, weight: .medium))
                    .foregroundStyle(accent).frame(width: Self.screen.width, height: Self.screen.height)
            } else {
                let frame = Self.frame(action)
                RoundedRectangle(cornerRadius: 4, style: .continuous).fill(accent)
                    .frame(width: frame.width, height: frame.height)
                    .offset(x: frame.minX, y: frame.minY)
            }
        }
        .frame(width: Self.screen.width, height: Self.screen.height)
        .accessibilityHidden(true)
    }

    /// The real placement on a screen a hundred times larger, drawn small.
    static func frame(_ action: WindowLayoutAction) -> CGRect {
        let inner = CGRect(x: 0, y: 0, width: screen.width - 8, height: screen.height - 8)
        if action == .center { return inner.insetBy(dx: inner.width * 0.2, dy: inner.height * 0.18).offsetBy(dx: 4, dy: 4) }
        let display = CGRect(x: 0, y: 0, width: inner.width * 100, height: inner.height * 100)
        let rect = WindowLayoutGeometry.rect(for: action, current: display, visibleFrame: display)
        return CGRect(x: 4 + rect.minX / 100, y: 4 + inner.height - rect.maxY / 100, width: rect.width / 100, height: rect.height / 100)
    }
}
