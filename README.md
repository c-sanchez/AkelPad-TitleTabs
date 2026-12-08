# TitleTabs Plugin for AkelPad 📑

**TitleTabs** is a native, lightweight plugin for the [AkelPad](http://akelpad.sourceforge.net/) text editor (v4.9.7+) that replaces the traditional title bar, menu bar, and tab strip with a modern **Windows 11-style custom title bar** featuring integrated document tabs.

It maximizes vertical editing space while keeping menus, tab management, and document switching fast and accessible.

## 📸 Screenshots

### Tabs on Titlebar
![tabs on titlebar](image.png)

### Search Bar
![search bar](image-1.png)

### Context Menu Options
![context menu options](image-2.png)

## ✨ Key Features

* **Tabs in the Title Bar:** Integrates rounded Windows 11-style tabs, a new-tab (`+`) button, and custom caption controls (Minimize, Maximize/Restore, Close) directly into the title bar using GDI+ (with GDI fallback) and full per-DPI scaling.
* **Compact Main Menu:** Moves AkelPad's main menu into a clean title bar menu button, including quick MDI document actions (*Minimize*, *Restore*, *Maximize*, *Close Document*) when running in MDI mode.
* **Quick Tab Search:** Includes an optional toggleable search popup to filter open tabs in real time (case-insensitive) with full keyboard navigation (`Up`, `Down`, `Enter`, `Escape`, `Ctrl+A`) and mouse wheel scrolling.
* **Smooth Drag-and-Drop & Scrolling:** Reorder tabs smoothly with animated transitions synced directly to AkelPad's internal tab order, and scroll through overflowed tabs with the mouse wheel.
* **Rich Tab Context Menu:** Right-click any tab to *Save*, *Save As*, *Rename* the file on disk (keeping its tab position), copy the file name/folder/full path, open the containing folder in *Explorer* or *CMD*, or batch-close tabs (*Left*, *Right*, *Others*).
* **Light, Dark & System Themes:** Automatically follows your Windows Light/Dark theme preference (updating live on system theme changes) or lets you force Light/Dark mode manually from **Options → TitleTabs → TitleBar Theme**.
* **Persistent Settings:** Automatically saves and loads your theme mode and search bar visibility in `TitleTabs.ini` next to the DLL.
* **Native Architecture:** Written entirely in [FreeBASIC](https://www.freebasic.net/) with zero external runtime dependencies.

## ⚙️ Installation

1. Go to the [Releases] page and download the latest compiled `.zip` file.
2. Extract the archive and choose the appropriate DLL architecture (`x86` or `x64`) for your AkelPad installation.
3. Place `TitleTabs.dll` inside your `AkelFiles\Plugs\` directory.
4. Restart AkelPad.
5. Go to **Options -> Plugins** (or press `Alt+P`), find `TitleTabs::Main`, and enable it (you can check **Autoload** so it starts automatically with AkelPad).
6. Customize theme mode or toggle the Tab Search button anytime from the title bar menu under **Options -> TitleTabs**. Settings are saved automatically to `TitleTabs.ini`.

## 🛠️ Compiling from Source

If you want to modify the code and compile it yourself, it is very straightforward:

1. Download and install [FreeBASIC](https://www.freebasic.net/).
2. Clone or download this repository.
3. Run the `Compile.bat` script included in the root folder.
4. The script will invoke `fbc` (FreeBASIC Compiler) and generate `TitleTabs.dll` automatically.

## 🤝 Contributing

Contributions, bug reports, and feature requests are highly appreciated! Feel free to open an issue or submit a pull request.

## 📜 License

This project is open-source and available under the MIT License.