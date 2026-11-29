import Foundation
import Vision

private func analyzeFile(_ path: UnsafePointer<CChar>, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>,
                         _ body: (VNImageRequestHandler) throws -> String) -> Int32 {
    do {
        let image = try loadCGImage(path: String(cString: path))
        out.pointee = strdup(try body(VNImageRequestHandler(cgImage: image)))
        return 0
    } catch AnalysisError.unreadableImage {
        out.pointee = strdup("cannot read image: \(String(cString: path))")
        return 1
    } catch {
        out.pointee = strdup(error.localizedDescription)
        return 2
    }
}

@c(pv_recognize_text)
public func pvRecognizeText(_ path: UnsafePointer<CChar>, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Int32 {
    analyzeFile(path, out, recognizeText(with:))
}

@c(pv_detect_faces)
public func pvDetectFaces(_ path: UnsafePointer<CChar>, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Int32 {
    analyzeFile(path, out, detectFaces(with:))
}

@c(pv_camera_start)
public func pvCameraStart(_ front: Int32, _ intervalMs: Int64, _ textIntervalMs: Int64) {
    Camera.shared.start(front: front != 0, intervalMs: intervalMs, textIntervalMs: textIntervalMs)
}

@c(pv_camera_stop)
public func pvCameraStop() {
    Camera.shared.stop()
}

@c(pv_camera_snapshot)
public func pvCameraSnapshot(_ state: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>,
                             _ faces: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>,
                             _ text: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Int64 {
    let snap = Camera.shared.snapshot()
    state.pointee = strdup(snap.state)
    faces.pointee = strdup(snap.faces)
    text.pointee = strdup(snap.text)
    return snap.seq
}
