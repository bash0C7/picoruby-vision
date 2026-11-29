import AVFoundation
import Foundation
import Vision

final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    static let shared = Camera()

    private let queue = DispatchQueue(label: "picoruby.vision.camera")
    private let lock = NSLock()
    private var session: AVCaptureSession?

    private var state = "stopped"
    private var faces = ""
    private var text = ""
    private var seq: Int64 = 0
    private var intervalMs: UInt64 = 500
    private var textIntervalMs: UInt64 = 2000
    private var facesAt: UInt64 = 0
    private var textAt: UInt64 = 0

    func start(front: Bool, intervalMs: Int64, textIntervalMs: Int64) {
        lock.withLock {
            self.intervalMs = UInt64(max(intervalMs, 0))
            self.textIntervalMs = UInt64(max(textIntervalMs, 0))
            if session == nil { state = "starting" }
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
            self.session?.stopRunning()
            self.session = nil
            self.lock.withLock {
                self.state = "stopped"
                self.faces = ""
                self.text = ""
            }
        }
    }

    func snapshot() -> (state: String, faces: String, text: String, seq: Int64) {
        lock.withLock { (state, faces, text, seq) }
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
        let capture = AVCaptureSession()
        if capture.canSetSessionPreset(.vga640x480) { capture.sessionPreset = .vga640x480 }
        guard capture.canAddInput(input) else {
            setState("error: camera input rejected")
            return
        }
        capture.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        guard capture.canAddOutput(output) else {
            setState("error: video output rejected")
            return
        }
        capture.addOutput(output)
        #if os(iOS)
        if let connection = output.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            if front && connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }
        #endif
        capture.startRunning()
        session = capture
        setState("running")
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = DispatchTime.now().uptimeNanoseconds / 1_000_000
        let (faceDue, textDue) = lock.withLock { (now - facesAt >= intervalMs, now - textAt >= textIntervalMs) }
        guard faceDue || textDue, let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixels, orientation: .up)
        do {
            let foundFaces = faceDue ? try detectFaces(with: handler) : nil
            let foundText = textDue ? try recognizeText(with: handler) : nil
            lock.withLock {
                if let foundFaces {
                    faces = foundFaces
                    facesAt = now
                }
                if let foundText {
                    text = foundText
                    textAt = now
                }
                seq += 1
            }
        } catch {
            setState("error: \(error.localizedDescription)")
        }
    }
}
