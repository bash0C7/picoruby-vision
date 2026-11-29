import AVFoundation
import CoreGraphics
import Foundation
import Vision

public struct Detections: Sendable {
    public let faces: [FaceInfo]
    public let texts: [RecognizedText]
    public let frameSize: CGSize
    public let front: Bool
    public let seq: Int64
}

public final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    public static let shared = Camera()

    private let queue = DispatchQueue(label: "picoruby.vision.camera")
    private let lock = NSLock()
    private var capture: AVCaptureSession?

    private var state = "stopped"
    private var faces: [FaceInfo] = []
    private var texts: [RecognizedText] = []
    private var frameSize = CGSize.zero
    private var front = true
    private var seq: Int64 = 0
    private var intervalMs: UInt64 = 500
    private var textIntervalMs: UInt64 = 2000
    private var facesAt: UInt64 = 0
    private var textAt: UInt64 = 0

    public var session: AVCaptureSession? {
        lock.withLock { capture }
    }

    public func detections() -> Detections {
        lock.withLock { Detections(faces: faces, texts: texts, frameSize: frameSize, front: front, seq: seq) }
    }

    func start(front: Bool, intervalMs: Int64, textIntervalMs: Int64) {
        lock.withLock {
            self.intervalMs = UInt64(max(intervalMs, 0))
            self.textIntervalMs = UInt64(max(textIntervalMs, 0))
            self.front = front
            if capture == nil { state = "starting" }
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            queue.async { self.open(front: front) }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.queue.async { self.open(front: front) }
                } else {
                    self.setState("denied")
                }
            }
        default:
            setState("denied")
        }
    }

    func stop() {
        queue.async {
            let running = self.lock.withLock { () -> AVCaptureSession? in
                let s = self.capture
                self.capture = nil
                self.state = "stopped"
                self.faces = []
                self.texts = []
                return s
            }
            running?.stopRunning()
        }
    }

    func snapshot() -> (state: String, faces: String, text: String, seq: Int64) {
        lock.withLock { (state, faceLines(faces), joinedText(texts), seq) }
    }

    private func setState(_ value: String) {
        lock.withLock { state = value }
    }

    private func open(front: Bool) {
        if session != nil {
            setState("running")
            return
        }
        #if os(iOS)
        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: front ? .front : .back)
        #else
        let device = AVCaptureDevice.default(for: .video)
        #endif
        guard let device else {
            setState("unavailable")
            return
        }
        let input: AVCaptureDeviceInput
        do {
            input = try AVCaptureDeviceInput(device: device)
        } catch {
            setState("error: \(error.localizedDescription)")
            return
        }
        let session = AVCaptureSession()
        if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
        guard session.canAddInput(input) else {
            setState("error: camera input rejected")
            return
        }
        session.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        guard session.canAddOutput(output) else {
            setState("error: video output rejected")
            return
        }
        session.addOutput(output)
        #if os(iOS)
        if let connection = output.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = false
            }
        }
        #endif
        session.startRunning()
        lock.withLock {
            capture = session
            state = "running"
        }
    }

    public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = DispatchTime.now().uptimeNanoseconds / 1_000_000
        let (faceDue, textDue) = lock.withLock { (now - facesAt >= intervalMs, now - textAt >= textIntervalMs) }
        guard faceDue || textDue, let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let size = CGSize(width: CVPixelBufferGetWidth(pixels), height: CVPixelBufferGetHeight(pixels))
        let handler = VNImageRequestHandler(cvPixelBuffer: pixels, orientation: .up)
        do {
            let foundFaces = faceDue ? try faceInfos(with: handler) : nil
            let foundTexts = textDue ? try recognizedTexts(with: handler) : nil
            lock.withLock {
                if let foundFaces {
                    faces = foundFaces
                    facesAt = now
                }
                if let foundTexts {
                    texts = foundTexts
                    textAt = now
                }
                frameSize = size
                seq += 1
            }
        } catch {
            setState("error: \(error.localizedDescription)")
        }
    }
}
