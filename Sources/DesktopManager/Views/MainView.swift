import SwiftUI

struct MainView: View {
    @StateObject private var displayManager = DisplayManager.shared
    @StateObject private var windowManager = WindowManager.shared
    @StateObject private var configStore = ConfigurationStore.shared

    @State private var selectedPreset: Preset?
    @State private var showingPresetEditor = false
    @State private var showingNewPresetSheet = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HeaderView(
                onRefresh: { displayManager.refreshDisplays() }
            )

            Divider()

            // Permission warning if needed
            if !windowManager.hasAccessibilityPermission {
                AccessibilityWarningView(
                    onRequestPermission: { windowManager.requestAccessibilityPermission() }
                )
            }

            // Connected Displays
            DisplaysSection(displays: displayManager.displays)

            Divider()

            // Presets List
            PresetsSection(
                presets: configStore.presets,
                onSelect: { preset in
                    selectedPreset = preset
                    showingPresetEditor = true
                },
                onDelete: { offsets in
                    configStore.deletePreset(at: offsets)
                },
                onMove: { source, destination in
                    configStore.movePreset(from: source, to: destination)
                },
                onLaunch: { preset in
                    launchPreset(preset)
                }
            )

            Divider()

            // Footer with New Preset button
            FooterView(
                onNewPreset: { showingNewPresetSheet = true },
                onQuit: { NSApp.terminate(nil) }
            )
        }
        .frame(width: 400)
        .sheet(isPresented: $showingPresetEditor) {
            if let preset = selectedPreset {
                PresetEditorView(
                    preset: preset,
                    displays: displayManager.displays,
                    onSave: { updatedPreset in
                        configStore.updatePreset(updatedPreset)
                        showingPresetEditor = false
                    },
                    onCancel: {
                        showingPresetEditor = false
                    }
                )
            }
        }
        .sheet(isPresented: $showingNewPresetSheet) {
            NewPresetSheet(
                displays: displayManager.displays,
                onSave: { newPreset in
                    configStore.addPreset(newPreset)
                    showingNewPresetSheet = false
                    selectedPreset = newPreset
                    showingPresetEditor = true
                },
                onCancel: {
                    showingNewPresetSheet = false
                }
            )
        }
    }

    private func launchPreset(_ preset: Preset) {
        let displays = displayManager.displays
        for appConfig in preset.apps {
            windowManager.launchAndPositionApp(config: appConfig, displays: displays)
        }
    }
}

// MARK: - Header View

struct HeaderView: View {
    let onRefresh: () -> Void

    var body: some View {
        HStack {
            Text("Desktop Manager")
                .font(.headline)
            Spacer()
            Button(action: onRefresh) {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Refresh displays")
        }
        .padding()
    }
}

// MARK: - Accessibility Warning

struct AccessibilityWarningView: View {
    let onRequestPermission: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text("Accessibility permission required")
                .font(.caption)
            Spacer()
            Button("Grant") {
                onRequestPermission()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.1))
    }
}

// MARK: - Displays Section

struct DisplaysSection: View {
    let displays: [DisplayInfo]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Connected Displays")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if displays.isEmpty {
                Text("No displays detected")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(displays) { display in
                    DisplayRow(display: display)
                }
            }
        }
        .padding()
    }
}

struct DisplayRow: View {
    let display: DisplayInfo

    var body: some View {
        HStack {
            Image(systemName: display.isMain ? "display" : "rectangle.on.rectangle")
                .foregroundColor(display.isMain ? .blue : .secondary)
            VStack(alignment: .leading) {
                Text(display.resolution)
                    .font(.system(.body, design: .monospaced))
                Text(display.isMain ? "Main Display" : "External Display")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(display.aspectRatio)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Presets Section

struct PresetsSection: View {
    let presets: [Preset]
    let onSelect: (Preset) -> Void
    let onDelete: (IndexSet) -> Void
    let onMove: (IndexSet, Int) -> Void
    let onLaunch: (Preset) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Presets")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal)
                .padding(.top)

            if presets.isEmpty {
                Text("No presets yet. Create one to get started!")
                    .foregroundColor(.secondary)
                    .italic()
                    .padding()
            } else {
                List {
                    ForEach(presets) { preset in
                        PresetRow(
                            preset: preset,
                            onSelect: { onSelect(preset) },
                            onLaunch: { onLaunch(preset) }
                        )
                    }
                    .onDelete(perform: onDelete)
                    .onMove(perform: onMove)
                }
                .listStyle(.plain)
                .frame(height: min(CGFloat(presets.count) * 60, 200))
            }
        }
    }
}

struct PresetRow: View {
    let preset: Preset
    let onSelect: () -> Void
    let onLaunch: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(preset.name)
                    .font(.body)
                Text("\(preset.apps.count) app(s) • \(preset.displayResolutions.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: onLaunch) {
                Image(systemName: "play.fill")
            }
            .buttonStyle(.borderless)
            .help("Launch preset")

            Button(action: onSelect) {
                Image(systemName: "pencil")
            }
            .buttonStyle(.borderless)
            .help("Edit preset")
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Footer View

struct FooterView: View {
    let onNewPreset: () -> Void
    let onQuit: () -> Void

    var body: some View {
        HStack {
            Button("Quit") {
                onQuit()
            }
            .buttonStyle(.borderless)

            Spacer()

            Button(action: onNewPreset) {
                Label("New Preset", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - New Preset Sheet

struct NewPresetSheet: View {
    let displays: [DisplayInfo]
    let onSave: (Preset) -> Void
    let onCancel: () -> Void

    @State private var presetName = ""
    @State private var selectedResolutions: Set<String> = []

    var body: some View {
        VStack(spacing: 16) {
            Text("New Preset")
                .font(.headline)

            TextField("Preset Name", text: $presetName)
                .textFieldStyle(.roundedBorder)

            VStack(alignment: .leading) {
                Text("Target Displays")
                    .font(.subheadline)

                ForEach(displays) { display in
                    Toggle(isOn: Binding(
                        get: { selectedResolutions.contains(display.matchKey) },
                        set: { isSelected in
                            if isSelected {
                                selectedResolutions.insert(display.matchKey)
                            } else {
                                selectedResolutions.remove(display.matchKey)
                            }
                        }
                    )) {
                        Text("\(display.resolution) (\(display.isMain ? "Main" : "External"))")
                    }
                }
            }

            HStack {
                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Create") {
                    let preset = Preset(
                        name: presetName.isEmpty ? "Untitled Preset" : presetName,
                        displayResolutions: Array(selectedResolutions)
                    )
                    onSave(preset)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(presetName.isEmpty)
            }
        }
        .padding()
        .frame(width: 350)
    }
}
