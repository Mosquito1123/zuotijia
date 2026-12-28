import UIKit
import XCTest
@testable import ZuoTiJia

final class OCRServiceTests: XCTestCase {
    private func renderedImage(text: String, size: CGSize = CGSize(width: 1100, height: 280), font: UIFont = .systemFont(ofSize: 46, weight: .semibold)) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: UIColor.black
            ]
            (text as NSString).draw(at: CGPoint(x: 40, y: size.height / 2 - font.lineHeight / 2), withAttributes: attributes)
        }
    }

    func testRecognizesPrintedQuestionFromImage() async throws {
        let image = renderedImage(text: "What is 7 + 8? Answer with the number.")
        let text = try await OCRService.recognizeText(in: image)
        let compact = text.lowercased().replacingOccurrences(of: "\n", with: " ")
        XCTAssertTrue(compact.contains("7"), "OCR 应识别出数字 7，实际：\(text)")
        XCTAssertTrue(compact.contains("8"), "OCR 应识别出数字 8，实际：\(text)")
        XCTAssertTrue(compact.contains("answer") || compact.contains("number"), "OCR 应识别出英文题干，实际：\(text)")
    }

    func testRecognizesChineseAndDigits() async throws {
        let image = renderedImage(text: "计算：12 + 30 = ？", font: .systemFont(ofSize: 64, weight: .semibold))
        let text = try await OCRService.recognizeText(in: image)
        let compact = text.replacingOccurrences(of: " ", with: "")
        XCTAssertTrue(compact.contains("12"), "OCR 应识别出中文题干中的数字，实际：\(text)")
        XCTAssertTrue(compact.contains("30"), "OCR 应识别出中文题干中的数字，实际：\(text)")
    }

    func testBlankImageThrowsNoText() async {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: CGSize(width: 500, height: 300), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 500, height: 300))
        }
        do {
            _ = try await OCRService.recognizeText(in: image)
            XCTFail("空白图片不应识别出文字")
        } catch let error as OCRServiceError {
            if case .noText = error {
                // expected
            } else {
                XCTFail("应抛出 noText，实际：\(error)")
            }
        } catch {
            XCTFail("应抛出 OCRServiceError.noText，实际：\(error)")
        }
    }

    func testJPEGCompressionProducesReadableImageData() throws {
        let image = renderedImage(text: "OCR 1/2 + 1/3")
        let data = try XCTUnwrap(OCRService.jpegData(for: image))
        XCTAssertFalse(data.isEmpty)
        XCTAssertNotNil(UIImage(data: data))
    }
}
