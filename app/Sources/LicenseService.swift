import Foundation
import CryptoKit

enum LicenseService {
    // Demo-only local checksum. No embedded secret and not a security boundary.
    static func makeCode(for identity: String) -> String { SHA256.hash(data: Data(("TrollOpenRebuild|" + identity).utf8)).prefix(8).map { String(format: "%02x", $0) }.joined().uppercased() }
    static func validate(_ code: String, identity: String) -> Bool { code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == makeCode(for: identity) }
}
