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

public struct FaceInfo: Sendable {
    public let box: CGRect
    public let mouthOpen: Double
    public let smile: Double
    public let brow: Double
    public let turn: Double
}

private func mean(_ values: [CGFloat]) -> Double {
    values.isEmpty ? 0 : Double(values.reduce(0, +)) / Double(values.count)
}

func faceInfo(_ face: VNFaceObservation) -> FaceInfo {
    var mouthOpen = 0.0
    var smile = 0.0
    var brow = 0.0
    var turn = 0.0
    let landmarks = face.landmarks
    let outer = landmarks?.outerLips?.normalizedPoints ?? []
    let inner = landmarks?.innerLips?.normalizedPoints ?? []
    if let left = outer.min(by: { $0.x < $1.x }), let right = outer.max(by: { $0.x < $1.x }), right.x > left.x {
        let width = Double(right.x - left.x)
        smile = (Double(left.y + right.y) / 2 - mean(outer.map(\.y))) / width
        if let top = inner.map(\.y).max(), let bottom = inner.map(\.y).min() {
            mouthOpen = Double(top - bottom) / width
        }
    }
    if let leftBrow = landmarks?.leftEyebrow?.normalizedPoints, let rightBrow = landmarks?.rightEyebrow?.normalizedPoints,
       let leftEye = landmarks?.leftEye?.normalizedPoints, let rightEye = landmarks?.rightEye?.normalizedPoints {
        brow = (mean(leftBrow.map(\.y)) + mean(rightBrow.map(\.y))) / 2 - (mean(leftEye.map(\.y)) + mean(rightEye.map(\.y))) / 2
    }
    if let leftEye = landmarks?.leftEye?.normalizedPoints, let rightEye = landmarks?.rightEye?.normalizedPoints,
       let nose = landmarks?.nose?.normalizedPoints, !nose.isEmpty {
        let leftX = mean(leftEye.map(\.x))
        let rightX = mean(rightEye.map(\.x))
        let span = abs(rightX - leftX)
        if span > 0 {
            turn = (mean(nose.map(\.x)) - (leftX + rightX) / 2) / span
        }
    }
    return FaceInfo(box: face.boundingBox, mouthOpen: mouthOpen, smile: smile, brow: brow, turn: turn)
}

func faceInfos(with handler: VNImageRequestHandler) throws -> [FaceInfo] {
    let request = VNDetectFaceLandmarksRequest()
    try handler.perform([request])
    return (request.results ?? []).map(faceInfo)
}

func joinedText(_ texts: [RecognizedText]) -> String {
    texts.map(\.string).joined(separator: "\n")
}

func faceLines(_ faces: [FaceInfo]) -> String {
    faces.map { f in
        "\(f.box.origin.x)\t\(f.box.origin.y)\t\(f.box.width)\t\(f.box.height)\t\(f.mouthOpen)\t\(f.smile)\t\(f.brow)\t\(f.turn)"
    }.joined(separator: "\n")
}

func recognizeText(with handler: VNImageRequestHandler) throws -> String {
    joinedText(try recognizedTexts(with: handler))
}

func detectFaces(with handler: VNImageRequestHandler) throws -> String {
    faceLines(try faceInfos(with: handler))
}
