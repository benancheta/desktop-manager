# Desktop Manager

A native macOS menu bar app that lets you create presets for launching and positioning applications on specific monitor configurations.

## Features

- **Screen Detection** - Automatically detects all connected displays with exact resolutions
- **Presets** - Create named configurations for different monitor setups (e.g., "Work Setup", "Home Office")
- **Visual Layout Editor** - Drag app windows on a miniature display preview to set positions
- **Position Capture** - Grab the current position of any running app window
- **Manual Trigger** - Launch and arrange all apps in a preset with one click
- **Persistent Storage** - Presets saved locally to `~/Library/Application Support/DesktopManager/`

## Requirements

- macOS 13.0 (Ventura) or later
- Accessibility permissions (required for window positioning)

## Installation

### Build from Source

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/desktop-manager.git
cd desktop-manager

# Build the app
./build.sh

# Run it
open DesktopManager.app

# Or install to Applications
cp -r DesktopManager.app /Applications/
```

### Grant Permissions

On first launch, you'll need to grant Accessibility permissions:

1. Open **System Settings**
2. Go to **Privacy & Security** → **Accessibility**
3. Enable **Desktop Manager**

This permission is required to move and resize windows of other applications.

## Usage

1. Click the **monitor icon** in your menu bar
2. Click **"New Preset"** to create a configuration
3. Name your preset and select target display resolutions
4. Click **+** to add applications via file picker
5. Position apps using one of these methods:
   - **Drag** the app rectangle in the visual layout editor
   - **Manually position** the actual app window, then click **"Capture Current Position"**
   - **Enter coordinates** directly in the position fields
6. Click **Save**
7. Click the **play button** (▶) next to a preset to launch and arrange all apps

## How It Works

- **Display Detection**: Uses CoreGraphics APIs to enumerate connected displays and their properties
- **Window Management**: Uses macOS Accessibility APIs (AXUIElement) to position windows
- **Persistence**: Presets stored as JSON in Application Support directory

## Project Structure

```
desktop-manager/
├── Package.swift                    # Swift package manifest
├── build.sh                         # Build script
├── Sources/DesktopManager/
│   ├── DesktopManagerApp.swift      # App entry, menu bar setup
│   ├── Info.plist                   # App metadata
│   ├── Models/
│   │   └── Models.swift             # Preset, AppConfiguration, DisplayInfo
│   ├── Managers/
│   │   ├── DisplayManager.swift     # Screen detection
│   │   ├── WindowManager.swift      # Window positioning
│   │   └── ConfigurationStore.swift # JSON persistence
│   └── Views/
│       ├── MainView.swift           # Main popover UI
│       └── PresetEditorView.swift   # Preset editor with visual layout
```

## Data Storage

Presets are saved locally to:
```
~/Library/Application Support/DesktopManager/presets.json
```

No cloud sync or network access - your data stays on your machine.

## License

MIT
