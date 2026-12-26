import UIKit
import Vision

enum OCRServiceError: LocalizedError {
    case invalidImage
    case noText

    var errorDescription: String? {
        switch self {
        case .invalidImage: "这张图片无法读取，换一张试试。"
        case .noText: "没有识别到文字。可以拍清楚一点，或直接手动输入题目。"
        }
    }
}

/// 端侧 OCR：图片只在本机处理，只把识别出的文字交给后续流程（选择 AI 老师时才会上传文字）。
enum OCRService {
    static func prepareImage(_ image: UIImage, maxDimension: CGFloat = 2400) -> UIImage {
        let maxSide = max(image.size.width, image.size.height)
        guard maxSide > 0 else { return image }
        let scale = min(1, maxDimension / maxSide)
        let target = CGSize(width: max(1, (image.size.width * scale).rounded()), height: max(1, (image.size.height * scale).rounded()))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    static func jpegData(for image: UIImage, quality: CGFloat = 0.72) -> Data? {
        prepareImage(image, maxDimension: 1600).jpegData(compressionQuality: quality)
    }

    static func recognizeText(in image: UIImage) async throws -> String {
        let prepared = prepareImage(image)
        guard let cgImage = prepared.cgImage else { throw OCRServiceError.invalidImage }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["zh-Hans", "en-US"]
                request.usesLanguageCorrection = true
                if #available(iOS 16.0, *) {
                    request.automaticallyDetectsLanguage = true
                }
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                    let observations = (request.results ?? []).sorted { lhs, rhs in
                        if abs(lhs.boundingBox.midY - rhs.boundingBox.midY) > 0.02 {
                            return lhs.boundingBox.midY > rhs.boundingBox.midY
                        }
                        return lhs.boundingBox.minX < rhs.boundingBox.minX
                    }
                    let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                    let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                    if text.isEmpty {
                        continuation.resume(throwing: OCRServiceError.noText)
                    } else {
                        continuation.resume(returning: text)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
