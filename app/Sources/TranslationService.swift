import Foundation

struct TranslationLanguage: Identifiable, Hashable {
    let id: String
    let title: String

    static let all: [TranslationLanguage] = [
        TranslationLanguage(id: "en", title: "English"),
        TranslationLanguage(id: "zh-CN", title: "简体中文"),
        TranslationLanguage(id: "zh-TW", title: "繁體中文"),
        TranslationLanguage(id: "ja", title: "日本語"),
        TranslationLanguage(id: "ko", title: "한국어")
    ]
}

enum TranslationError: LocalizedError {
    case emptyText
    case badURL
    case badResponse
    case http(Int)
    case service(String)

    var errorDescription: String? {
        switch self {
        case .emptyText: return "请输入要翻译的文字"
        case .badURL: return "请求地址无效"
        case .badResponse: return "翻译服务返回了无法识别的结果"
        case .http(let code): return "网络请求失败（HTTP \(code)）"
        case .service(let detail): return detail
        }
    }
}

/// 真实翻译接口：MyMemory 公共免费 API（https://mymemory.translated.net），无需 key。
/// 免费额度按 IP 限制（约每天 5000 字），超出后接口会在 responseStatus 中返回非 200 的错误。
struct TranslationService {
    var endpoint = URL(string: "https://api.mymemory.translated.net/get")!

    func translate(_ text: String, from source: String, to target: String) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranslationError.emptyText }
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw TranslationError.badURL
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "langpair", value: "\(source)|\(target)"),
            URLQueryItem(name: "de", value: "trollopen-rebuild@example.invalid")
        ]
        guard let url = components.url else { throw TranslationError.badURL }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("TrollOpenRebuild/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw TranslationError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw TranslationError.http(http.statusCode) }

        struct Payload: Decodable {
            struct ResponseData: Decodable {
                let translatedText: String?
            }
            let responseData: ResponseData?
            let responseStatus: Int?
            let responseDetails: String?
        }
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        if let status = payload.responseStatus, status != 200 {
            throw TranslationError.service(payload.responseDetails ?? "翻译服务错误（\(status)）")
        }
        guard let translated = payload.responseData?.translatedText, !translated.isEmpty else {
            throw TranslationError.badResponse
        }
        return Self.decodeHTMLEntities(translated)
    }

    static func decodeHTMLEntities(_ input: String) -> String {
        var result = input
        let map: [(String, String)] = [
            ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"),
            ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " ")
        ]
        for (entity, plain) in map {
            result = result.replacingOccurrences(of: entity, with: plain)
        }
        return result
    }
}
