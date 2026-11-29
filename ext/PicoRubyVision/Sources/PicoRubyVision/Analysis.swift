import Foundation
import ImageIO
import Vision

enum AnalysisError: Error {
    case unreadableImage
}

func loadCGImage(path: String) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw AnalysisError.unreadableImage
    }
    return image
}

func recognizeText(with handler: VNImageRequestHandler) throws -> String {
    let request = VNRecognizeTextRequest()
    request.recognitionLanguages = ["ja-JP", "en-US"]
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    try handler.perform([request])
    return (request.results ?? [])
        .compactMap { $0.topCandidates(1).first?.string }
        .joined(separator: "\n")
}

func detectFaces(with handler: VNImageRequestHandler) throws -> String {
    let request = VNDetectFaceRectanglesRequest()
    try handler.perform([request])
    return (request.results ?? [])
        .map { face in
            let box = face.boundingBox
            return "\(box.origin.x)\t\(box.origin.y)\t\(box.width)\t\(box.height)"
        }
        .joined(separator: "\n")
}
