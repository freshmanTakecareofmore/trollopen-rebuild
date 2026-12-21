import Foundation
import Vision
import UIKit

enum FeatureServices {
    static func recognize(_ image: UIImage, completion: @escaping (String) -> Void) {
        guard let cg = image.cgImage else { completion(""); return }
        let request = VNRecognizeTextRequest { request, _ in
            let text = (request.results as? [VNRecognizedTextObservation] ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            DispatchQueue.main.async { completion(text) }
        }
        request.recognitionLevel = .accurate
        DispatchQueue.global(qos: .userInitiated).async { try? VNImageRequestHandler(cgImage: cg).perform([request]) }
    }
    static var storageSummary: String {
        let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])
        guard let total = values?.volumeTotalCapacity, let free = values?.volumeAvailableCapacity else { return "Unavailable" }
        return ByteCountFormatter.string(fromByteCount: Int64(total - free), countStyle: .file) + " used / " + ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)
    }
    static func translatePlaceholder(_ text: String) -> String { "翻译服务占位：\n" + text }
}
