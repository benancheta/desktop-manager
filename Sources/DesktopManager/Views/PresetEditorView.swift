import SwiftUI
import UniformTypeIdentifiers

struct PresetEditorView: View {
    @State var preset: Preset
    let displays: [DisplayInfo]
    let onSave: (Preset) -> Void
    let onCancel: () -> Void

    @State private var selectedAppConfig: AppConfiguration?
    @State private var showingFilePicker = false
    @State private var selectedTargetDisplay: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                TextField("Preset Name", text: $preset.name)
                    .textFieldStyle(.roundedBorder)
                    .font(.headline)
                Spacer()
            }
            .padding()

            Divider()

            // Visual Layout Section
            ScreenLayoutView(
                displays: displays,
                apps: preset.apps,
                selectedApp: $selectedAppConfig,
                onUpdateApp: { app in
                    preset.updateApp(app)
                }
            )
            .frame(height: 250)

            Divider()

            // App List
            AppListSection(
                apps: preset.apps,
                selectedApp: $selectedAppConfig,
                onAddApp: { showingFilePicker = true },
                onDeleteApp: { app in
                    preset.removeApp(app)
                    if selectedAppConfig?.id == app.id {
                        selectedAppConfig = nil
                    }
                }
            )

            Divider()

            // Selected App Editor
            if let selectedApp = selectedAppConfig {
                AppConfigEditor(
                    config: Binding(
                        get: { selectedApp },
                        set: { newConfig in
                            selectedAppConfig = newConfig
                            preset.updateApp(newConfig)
                        }
                    ),
                    displays: displays,
                    onCapturePosition: {
                        captureCurrentPosition(for: selectedApp)
                    }
                )
            } else {
                Text("Select an app to edit its position")
                    .foregroundColor(.secondary)
                    .frame(height: 100)
            }

            Divider()

            // Footer
            HStack {
                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save") {
                    onSave(preset)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 600, height: 700)
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [UTType.application],
            allowsMultipleSelection: false
        ) { result in
            handleFileSelection(result)
        }
        .onAppear {
            if selectedTargetDisplay.isEmpty, let first = displays.first {
                selectedTargetDisplay = first.matchKey
            }
        }
    }

    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let path = url.path

            // Get app info
            let bundle = Bundle(url: url)
            let appName = bundle?.infoDictionary?["CFBundleName"] as? String
                ?? bundle?.infoDictionary?["CFBundleDisplayName"] as? String
                ?? url.deletingPathExtension().lastPathComponent
            let bundleId = bundle?.bundleIdentifier

            // Use first display as default target
            let targetDisplay = selectedTargetDisplay.isEmpty
                ? (displays.first?.matchKey ?? "")
                : selectedTargetDisplay

            let newApp = AppConfiguration(
                appPath: path,
                appName: appName,
                bundleIdentifier: bundleId,
                targetDisplayResolution: targetDisplay,
                windowX: 100,
                windowY: 100,
                windowWidth: 800,
                windowHeight: 600
            )

            preset.addApp(newApp)
            selectedAppConfig = newApp

        case .failure(let error):
            print("File selection error: \(error)")
        }
    }

    private func captureCurrentPosition(for config: AppConfiguration) {
        // Find the running app and capture its window position
        if let runningApp = WindowManager.shared.findRunningApp(path: config.appPath),
           let windowInfo = WindowManager.shared.captureWindowInfo(for: runningApp) {

            // Find which display the window is on
            if let display = displays.first(where: { $0.id == windowInfo.displayId }) {
                var updatedConfig = config
                updatedConfig.targetDisplayResolution = display.matchKey
                // Convert to display-relative coordinates
                updatedConfig.windowX = Int(windowInfo.frame.origin.x) - display.originX
                updatedConfig.windowY = Int(windowInfo.frame.origin.y) - display.originY
                updatedConfig.windowWidth = Int(windowInfo.frame.width)
                updatedConfig.windowHeight = Int(windowInfo.frame.height)

                selectedAppConfig = updatedConfig
                preset.updateApp(updatedConfig)
            }
        }
    }
}

// MARK: - Screen Layout View (Visual Editor)

struct ScreenLayoutView: View {
    let displays: [DisplayInfo]
    let apps: [AppConfiguration]
    @Binding var selectedApp: AppConfiguration?
    let onUpdateApp: (AppConfiguration) -> Void

    // Scale factor to fit displays in view
    private let maxViewWidth: CGFloat = 560
    private let maxViewHeight: CGFloat = 200

    private var scaleFactor: CGFloat {
        guard !displays.isEmpty else { return 1.0 }

        // Calculate total bounds of all displays
        let minX = displays.map { $0.originX }.min() ?? 0
        let minY = displays.map { $0.originY }.min() ?? 0
        let maxX = displays.map { $0.originX + $0.width }.max() ?? 1920
        let maxY = displays.map { $0.originY + $0.height }.max() ?? 1080

        let totalWidth = CGFloat(maxX - minX)
        let totalHeight = CGFloat(maxY - minY)

        let scaleX = (maxViewWidth - 40) / totalWidth
        let scaleY = (maxViewHeight - 40) / totalHeight

        return min(scaleX, scaleY, 0.15) // Cap at 0.15 to keep reasonable size
    }

    private var displayOffset: CGPoint {
        let minX = displays.map { $0.originX }.min() ?? 0
        let minY = displays.map { $0.originY }.min() ?? 0
        return CGPoint(x: CGFloat(-minX), y: CGFloat(-minY))
    }

    var body: some View {
        VStack {
            Text("Display Layout")
                .font(.subheadline)
                .foregroundColor(.secondary)

            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.05))

                // Displays
                ForEach(displays) { display in
                    DisplayPreview(
                        display: display,
                        scaleFactor: scaleFactor,
                        offset: displayOffset,
                        apps: apps.filter { $0.targetDisplayResolution == display.matchKey },
                        selectedApp: $selectedApp,
                        onUpdateApp: onUpdateApp
                    )
                }
            }
        }
        .padding()
    }
}

struct DisplayPreview: View {
    let display: DisplayInfo
    let scaleFactor: CGFloat
    let offset: CGPoint
    let apps: [AppConfiguration]
    @Binding var selectedApp: AppConfiguration?
    let onUpdateApp: (AppConfiguration) -> Void

    var body: some View {
        let x = (CGFloat(display.originX) + offset.x) * scaleFactor + 20
        let y = (CGFloat(display.originY) + offset.y) * scaleFactor + 20
        let width = CGFloat(display.width) * scaleFactor
        let height = CGFloat(display.height) * scaleFactor

        ZStack(alignment: .topLeading) {
            // Display border
            RoundedRectangle(cornerRadius: 4)
                .stroke(display.isMain ? Color.blue : Color.gray, lineWidth: 2)
                .frame(width: width, height: height)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.8))
                )

            // Display label
            VStack(alignment: .leading) {
                Text(display.resolution)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(4)

            // App windows
            ForEach(apps) { app in
                AppWindowPreview(
                    app: app,
                    scaleFactor: scaleFactor,
                    isSelected: selectedApp?.id == app.id,
                    onSelect: { selectedApp = app },
                    onMove: { newX, newY in
                        var updated = app
                        updated.windowX = Int(newX / scaleFactor)
                        updated.windowY = Int(newY / scaleFactor)
                        onUpdateApp(updated)
                        selectedApp = updated
                    }
                )
            }
        }
        .position(x: x + width/2, y: y + height/2)
    }
}

struct AppWindowPreview: View {
    let app: AppConfiguration
    let scaleFactor: CGFloat
    let isSelected: Bool
    let onSelect: () -> Void
    let onMove: (CGFloat, CGFloat) -> Void

    @State private var dragOffset: CGSize = .zero

    var body: some View {
        let width = CGFloat(app.windowWidth) * scaleFactor
        let height = CGFloat(app.windowHeight) * scaleFactor
        let x = CGFloat(app.windowX) * scaleFactor
        let y = CGFloat(app.windowY) * scaleFactor

        RoundedRectangle(cornerRadius: 2)
            .fill(isSelected ? Color.blue.opacity(0.3) : Color.green.opacity(0.3))
            .frame(width: max(width, 20), height: max(height, 15))
            .overlay(
                RoundedRectangle(cornerRadius: 2)
                    .stroke(isSelected ? Color.blue : Color.green, lineWidth: isSelected ? 2 : 1)
            )
            .overlay(
                Text(app.appName)
                    .font(.system(size: 8))
                    .lineLimit(1)
                    .truncationMode(.tail)
            )
            .position(x: x + width/2 + dragOffset.width, y: y + height/2 + dragOffset.height)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = value.translation
                    }
                    .onEnded { value in
                        let newX = x + value.translation.width
                        let newY = y + value.translation.height
                        onMove(newX, newY)
                        dragOffset = .zero
                    }
            )
            .onTapGesture {
                onSelect()
            }
    }
}

// MARK: - App List Section

struct AppListSection: View {
    let apps: [AppConfiguration]
    @Binding var selectedApp: AppConfiguration?
    let onAddApp: () -> Void
    let onDeleteApp: (AppConfiguration) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Applications")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: onAddApp) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            if apps.isEmpty {
                Text("Click + to add applications")
                    .foregroundColor(.secondary)
                    .italic()
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(apps) { app in
                            AppChip(
                                app: app,
                                isSelected: selectedApp?.id == app.id,
                                onSelect: { selectedApp = app },
                                onDelete: { onDeleteApp(app) }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .frame(height: 80)
    }
}

struct AppChip: View {
    let app: AppConfiguration
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(app.appName)
                .font(.caption)
                .lineLimit(1)

            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 1)
        )
        .onTapGesture {
            onSelect()
        }
    }
}

// MARK: - App Config Editor

struct AppConfigEditor: View {
    @Binding var config: AppConfiguration
    let displays: [DisplayInfo]
    let onCapturePosition: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Edit: \(config.appName)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Button("Capture Current Position") {
                    onCapturePosition()
                }
                .controlSize(.small)
                .help("Capture the current window position of this app")
            }

            HStack(spacing: 16) {
                // Target Display Picker
                VStack(alignment: .leading) {
                    Text("Display")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("", selection: $config.targetDisplayResolution) {
                        ForEach(displays) { display in
                            Text(display.resolution)
                                .tag(display.matchKey)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 120)
                }

                // Position
                VStack(alignment: .leading) {
                    Text("Position (X, Y)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        TextField("X", value: $config.windowX, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 60)
                        TextField("Y", value: $config.windowY, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 60)
                    }
                }

                // Size
                VStack(alignment: .leading) {
                    Text("Size (W x H)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        TextField("W", value: $config.windowWidth, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 60)
                        TextField("H", value: $config.windowHeight, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 60)
                    }
                }
            }
        }
        .padding()
    }
}
