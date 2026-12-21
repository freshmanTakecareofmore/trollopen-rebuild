import SwiftUI
import UIKit

final class AppStore: ObservableObject {
    @Published var shortcuts: [AppShortcut] = [] { didSet { save() } }
    @Published var menuOpen = false
    private let key = "shortcuts.v1"
    init() {
        if let data = UserDefaults.standard.data(forKey: key), let saved = try? JSONDecoder().decode([AppShortcut].self, from: data) { shortcuts = saved }
        if shortcuts.isEmpty { shortcuts = [AppShortcut(name: "Safari", symbol: "safari", url: "https://apple.com"), AppShortcut(name: "设置", symbol: "gear", url: "App-prefs:")] }
    }
    private func save() { if let data = try? JSONEncoder().encode(shortcuts) { UserDefaults.standard.set(data, forKey: key) } }
    func add(name: String, url: String) { shortcuts.append(AppShortcut(name: name, symbol: "app", url: url)) }
    func open(_ shortcut: AppShortcut) { guard let url = URL(string: shortcut.url) else { return }; UIApplication.shared.open(url) }
}
