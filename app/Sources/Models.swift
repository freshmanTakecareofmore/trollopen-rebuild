import Foundation

struct AppShortcut: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var symbol: String
    var url: String
}

enum Feature: String, CaseIterable, Identifiable {
    case screenshot, ocr, translate, storage, license
    var id: String { rawValue }
    var title: String { ["截图 / Screenshot", "文字识别 / OCR", "翻译 / Translate", "存储 / Storage", "授权 / License"][Self.allCases.firstIndex(of: self)!] }
    var symbol: String { ["camera", "text.viewfinder", "character.bubble", "internaldrive", "key"][Self.allCases.firstIndex(of: self)!] }
}
