import SwiftUI

/// Preset Picker for iPhone and iPad.
///
/// The app is the same Preset Picker UI as the desktop and web versions (HTML in Web/, built by
/// tools/build_ios_web.py), running fully offline in a web view. Photos are picked from the photo
/// library or the Files app; the export (photos + .xmp sidecars) is shared as a .zip.
@main
struct PresetPickerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            // Shown for a moment before the page draws its first frame.
            (scheme == .dark ? Color.charcoal : Color.cream).ignoresSafeArea()
            // The page fills the whole screen (the loading screen goes edge to edge);
            // app.css keeps content clear of the notch and home bar.
            WebView().ignoresSafeArea()
        }
    }
}

extension Color {
    static let charcoal = Color(red: 0x1E / 255, green: 0x1B / 255, blue: 0x18 / 255)
    static let cream = Color(red: 0xF3 / 255, green: 0xED / 255, blue: 0xE2 / 255)
}
