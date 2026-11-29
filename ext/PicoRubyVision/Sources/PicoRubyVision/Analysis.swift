import CoreGraphics
import Foundation
import ImageIO
import Vision

let minimumTextConfidence: VNConfidence = 0.5

enum AnalysisError: Error {
    case unreadableImage
}

public struct RecognizedText: Sendable {
    public let box: CGRect
    public let string: String
}

func loadCGImage(path: String) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw AnalysisError.unreadableImage
    }
    return image
}

func recognizedTexts(with handler: VNImageRequestHandler) throws -> [RecognizedText] {
    let request = VNRecognizeTextRequest()
    request.recognitionLanguages = ["ja-JP", "en-US"]
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    try handler.perform([request])
    return (request.results ?? []).compactMap { observation in
        guard let best = observation.topCandidates(1).first, best.confidence >= minimumTextConfidence else { return nil }
        return RecognizedText(box: observation.boundingBox, string: best.string)
    }
}

func faceBoxes(with handler: VNImageRequestHandler) throws -> [CGRect] {
    let request = VNDetectFaceRectanglesRequest()
    try handler.perform([request])
    return (request.results ?? []).map(\.boundingBox)
}

func joinedText(_ texts: [RecognizedText]) -> String {
    texts.map(\.string).joined(separator: "\n")
}

func faceLines(_ boxes: [CGRect]) -> String {
    boxes.map { "\($0.origin.x)\t\($0.origin.y)\t\($0.width)\t\($0.height)" }.joined(separator: "\n")
}

func recognizeText(with handler: VNImageRequestHandler) throws -> String {
    joinedText(try recognizedTexts(with: handler))
}

func detectFaces(with handler: VNImageRequestHandler) throws -> String {
    faceLines(try faceBoxes(with: handler))
}
