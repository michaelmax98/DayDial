import SwiftUI
import AppKit
import ServiceManagement

/// Collapsible section header chip — shared design language with BetterBattery.
struct SectionHeader: View {
    let icon: String
    let title: String
    let tint: [Color]
    @Binding var expanded: Bool

    private var colors: [Color] {
        tint.count >= 2 ? tint : [tint.first ?? .gray, tint.first ?? .gray]
    }

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) {
                expanded.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(expanded ? 0 : -90))
            }
            .foregroundStyle(
                LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
            )
            .padding(.vertical, 6)
            .padding(.horizontal, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: colors.map { $0.opacity(0.12) },
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct PanelView: View {
    @ObservedObject var ticker: Ticker
    @ObservedObject private var updater = UpdateChecker.shared
    @AppStorage(DefaultsKey.dayMode) private var dayModeRaw = DayMode.waking.rawValue
    @AppStorage(DefaultsKey.glyphMode) private var glyphModeRaw = GlyphMode.time.rawValue
    @AppStorage(DefaultsKey.wakingStartMinutes) private var wakingStart = 7 * 60
    @AppStorage(DefaultsKey.wakingEndMinutes) private var wakingEnd = 23 * 60
    @AppStorage(DefaultsKey.workStartMinutes) private var workStart = 9 * 60
    @AppStorage(DefaultsKey.workEndMinutes) private var workEnd = 17 * 60
    @AppStorage(DefaultsKey.latitude) private var latitude = 37.77
    @AppStorage(DefaultsKey.longitude) private var longitude = -122.42
    @AppStorage(DefaultsKey.showSettingsSection) private var showSettingsSection = false
    @State private var launchAtLogin = false

    // SMAppService needs a real bundle; hide the toggle under `swift run`.
    private var canManageLoginItem: Bool {
        Bundle.main.bundleIdentifier != nil
    }

    private var mode: DayMode {
        DayMode(rawValue: dayModeRaw) ?? .waking
    }

    var body: some View {
        let bounds = DayMath.bounds(
            mode: mode,
            now: ticker.now,
            wakingStart: wakingStart,
            wakingEnd: wakingEnd,
            workStart: workStart,
            workEnd: workEnd,
            latitude: latitude,
            longitude: longitude
        )
        let fraction = DayMath.fractionRemaining(now: ticker.now, bounds: bounds)
        let seconds = DayMath.secondsRemaining(now: ticker.now, bounds: bounds)
        let accent = DialAccent.color(forRemaining: fraction)

        VStack(alignment: .leading, spacing: 12) {
            // Zone 1 — hero
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.12), lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: max(0.02, CGFloat(min(1, fraction))))
                        .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.6), value: Int(fraction * 1000))
                    VStack(spacing: 0) {
                        Text("\(Int((min(1, max(0, fraction)) * 100).rounded()))%")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .animation(.easeOut(duration: 0.6), value: Int(fraction * 1000))
                        Text("left")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 68, height: 68)

                VStack(alignment: .leading, spacing: 2) {
                    Text(fraction > 0 ? DayMath.timeLeftString(seconds) : "Done")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 0.3), value: Int(seconds / 60))
                    Text(caption(fraction: fraction))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Label(
                        "\(DayMath.clockString(bounds.start)) – \(DayMath.clockString(bounds.end))\(bounds.isDaylightFallback ? " (approx)" : "")",
                        systemImage: mode == .daylight ? "sun.max" : "clock"
                    )
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
                }

                Spacer(minLength: 0)
            }

            Divider()

            // Zone 2 — fun progress tiles
            HStack(spacing: 6) {
                progressTile(title: "Year", fraction: DayMath.yearFraction(now: ticker.now), tint: DialAccent.blue)
                progressTile(title: "Week", fraction: DayMath.weekFraction(now: ticker.now), tint: DialAccent.green)
                dayTile
            }

            Divider()

            // Zone 3 — settings
            settingsSection

            Divider()

            // Zone 4 — update controls live at the very bottom (standing rule).
            footer
        }
        .padding(14)
        .frame(width: 324)
        .onAppear {
            if canManageLoginItem {
                launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }

    private func caption(fraction: Double) -> String {
        if fraction <= 0 {
            return mode == .daylight ? "the sun has set" : "day complete — see you tomorrow"
        }
        if fraction >= 1 {
            return mode == .daylight ? "before sunrise" : "hasn't started yet"
        }
        return mode == .daylight ? "of daylight left" : "left in your \(mode.noun)"
    }

    // MARK: - Tiles

    private func progressTile(title: String, fraction: Double, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(Int((min(1, max(0, fraction)) * 100).rounded()))%")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.6), value: Int(fraction * 1000))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.10))
                    Capsule()
                        .fill(tint)
                        .frame(width: geo.size.width * CGFloat(min(1, max(0, fraction))))
                        // Matches the hero ring, so every bar in the panel
                        // glides on the 1 Hz tick instead of stepping.
                        .animation(.easeOut(duration: 0.6), value: Int(fraction * 1000))
                }
            }
            .frame(height: 3)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint.opacity(0.09))
        )
    }

    private var dayTile: some View {
        let info = DayMath.dayOfYear(now: ticker.now)
        return VStack(alignment: .leading, spacing: 4) {
            Text("Day")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(info.day)")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text("of \(info.total)")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(DialAccent.orange.opacity(0.09))
        )
    }

    // MARK: - Settings

    @ViewBuilder
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(icon: "gearshape.fill", title: "Settings", tint: [.gray], expanded: $showSettingsSection)

            if showSettingsSection {
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Day means")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Day means", selection: $dayModeRaw) {
                            ForEach(DayMode.allCases) { mode in
                                Text(mode.label).tag(mode.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    if mode == .waking {
                        boundRow(label: "Start", value: $wakingStart)
                        boundRow(label: "End", value: $wakingEnd)
                    }
                    if mode == .work {
                        boundRow(label: "Start", value: $workStart)
                        boundRow(label: "End", value: $workEnd)
                    }
                    if mode == .daylight {
                        HStack(spacing: 6) {
                            Text("Lat")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("37.77", value: $latitude, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .controlSize(.mini)
                                .frame(width: 64)
                            Text("Lon")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("-122.42", value: $longitude, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .controlSize(.mini)
                                .frame(width: 64)
                            Spacer()
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Menu bar shows")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Menu bar shows", selection: $glyphModeRaw) {
                            ForEach(GlyphMode.allCases) { mode in
                                Text(mode.label).tag(mode.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    if canManageLoginItem {
                        Toggle("Launch at login", isOn: $launchAtLogin)
                            .toggleStyle(.switch)
                            .controlSize(.mini)
                            .onChange(of: launchAtLogin) { enabled in
                                updateLoginItem(enabled)
                            }
                    }
                }
                .padding(.leading, 4)
            }
        }
    }

    private func boundRow(label: String, value: Binding<Int>) -> some View {
        HStack(spacing: 6) {
            Text("\(label): \(DayMath.minutesLabel(value.wrappedValue))")
                .font(.caption)
                .monospacedDigit()
            Spacer()
            Stepper("", value: value, in: 0...1440, step: 30)
                .labelsHidden()
                .controlSize(.mini)
        }
    }

    // MARK: - Footer (update controls + Quit)

    @ViewBuilder
    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let available = updater.availableVersion {
                HStack(spacing: 8) {
                    Label("v\(available) available", systemImage: "arrow.down.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Spacer()
                    Button(updater.isInstalling ? "Installing…" : "Install Update") {
                        updater.installUpdate()
                    }
                    .controlSize(.small)
                    .disabled(updater.isInstalling)
                    Button("Quit") {
                        NSApplication.shared.terminate(nil)
                    }
                    .controlSize(.small)
                    .keyboardShortcut("q")
                }
            } else {
                HStack(spacing: 8) {
                    if updater.currentVersion != nil {
                        Button(updater.isChecking ? "Checking…" : "Check for Updates") {
                            updater.check(userInitiated: true)
                        }
                        .controlSize(.small)
                        .disabled(updater.isChecking)
                    }
                    if let current = updater.currentVersion {
                        Text("v\(current)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        if let url = URL(string: "https://buymeacoffee.com/michaelmaxwell") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        Image(systemName: "cup.and.saucer.fill")
                    }
                    .controlSize(.small)
                    .help("Enjoying it? Buy me a coffee")
                    Button("Quit") {
                        NSApplication.shared.terminate(nil)
                    }
                    .controlSize(.small)
                    .keyboardShortcut("q")
                }
            }
            if let status = updater.statusMessage {
                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func updateLoginItem(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
