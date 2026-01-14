import Foundation

class ConfigurationStore: ObservableObject {
    static let shared = ConfigurationStore()

    @Published var presets: [Preset] = []

    private let fileManager = FileManager.default
    private var configURL: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("DesktopManager", isDirectory: true)

        // Create directory if needed
        if !fileManager.fileExists(atPath: appDir.path) {
            try? fileManager.createDirectory(at: appDir, withIntermediateDirectories: true)
        }

        return appDir.appendingPathComponent("presets.json")
    }

    private init() {
        loadPresets()
    }

    // MARK: - Persistence

    func loadPresets() {
        guard fileManager.fileExists(atPath: configURL.path) else {
            presets = []
            return
        }

        do {
            let data = try Data(contentsOf: configURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            presets = try decoder.decode([Preset].self, from: data)
        } catch {
            print("Failed to load presets: \(error)")
            presets = []
        }
    }

    func savePresets() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(presets)
            try data.write(to: configURL, options: .atomic)
        } catch {
            print("Failed to save presets: \(error)")
        }
    }

    // MARK: - CRUD Operations

    func addPreset(_ preset: Preset) {
        presets.append(preset)
        savePresets()
    }

    func updatePreset(_ preset: Preset) {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[index] = preset
            savePresets()
        }
    }

    func deletePreset(_ preset: Preset) {
        presets.removeAll { $0.id == preset.id }
        savePresets()
    }

    func deletePreset(at offsets: IndexSet) {
        presets.remove(atOffsets: offsets)
        savePresets()
    }

    func movePreset(from source: IndexSet, to destination: Int) {
        presets.move(fromOffsets: source, toOffset: destination)
        savePresets()
    }

    // MARK: - Queries

    func getPreset(byId id: UUID) -> Preset? {
        presets.first { $0.id == id }
    }

    func getPresetsForCurrentDisplays() -> [Preset] {
        let currentResolutions = Set(DisplayManager.shared.getCurrentDisplayResolutions())
        return presets.filter { preset in
            let presetResolutions = Set(preset.displayResolutions)
            return presetResolutions.isSubset(of: currentResolutions)
        }
    }
}
