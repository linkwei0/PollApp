//
//  HandDetection.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import AVFoundation
import Vision
import ImageIO
import Combine

final class HandsUpSnapshotSession: NSObject, ObservableObject {
    // MARK: - Properties
    @Published var isRunning = false

    var preferredPosition: AVCaptureDevice.Position = .back
    var onResult: ((Int) -> Void)?
    var onError: ((Error) -> Void)?
    
    var captureSession: AVCaptureSession { cap }

    private let cap = AVCaptureSession()
    private let photoOut = AVCapturePhotoOutput()

    // MARK: - Public methods
    func start() throws {
        try configure()
        
        DispatchQueue.global(qos: .userInitiated).async {
            self.cap.startRunning()
            DispatchQueue.main.async { self.isRunning = self.cap.isRunning }
        }
    }

    func stop() {
        DispatchQueue.global(qos: .userInitiated).async {
            if self.cap.isRunning { self.cap.stopRunning() }
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    func toggleCamera() {
        preferredPosition = (preferredPosition == .back) ? .front : .back
        reconfigureInput()
    }

    func shutter() {
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .off
        photoOut.capturePhoto(with: settings, delegate: self)
    }

    // MARK: - Private methods
    private func configure() throws {
        cap.beginConfiguration()
        cap.sessionPreset = .photo

        guard let dev = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: preferredPosition)
              ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            throw NSError(domain: "Camera", code: -10, userInfo: [NSLocalizedDescriptionKey: "Камера недоступна"])
        }
        let inp = try AVCaptureDeviceInput(device: dev)
        guard cap.canAddInput(inp) else { throw NSError(domain: "Camera", code: -11, userInfo: [NSLocalizedDescriptionKey: "Нельзя добавить"]) }
        cap.addInput(inp)

        guard cap.canAddOutput(photoOut) else { throw NSError(domain: "Camera", code: -12, userInfo: [NSLocalizedDescriptionKey: "Нельзя добавить"]) }
        cap.addOutput(photoOut)
        cap.commitConfiguration()
    }

    private func reconfigureInput() {
        DispatchQueue.global(qos: .userInitiated).async {
            self.cap.beginConfiguration()
            for i in self.cap.inputs { self.cap.removeInput(i) }
            if let dev = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: self.preferredPosition),
               let inp = try? AVCaptureDeviceInput(device: dev), self.cap.canAddInput(inp) {
                self.cap.addInput(inp)
            }
            self.cap.commitConfiguration()
        }
    }
    
    private func anyHandRaised(_ o: VNHumanBodyPoseObservation) -> Bool {
        
        func joint(_ n: VNHumanBodyPoseObservation.JointName, min: Float = 0.2) -> VNRecognizedPoint? {
            guard let p = try? o.recognizedPoint(n),
                    p.confidence >= min else { return nil }
            return p
        }
        
        func side(_ w: VNHumanBodyPoseObservation.JointName,
                  _ e: VNHumanBodyPoseObservation.JointName,
                  _ s: VNHumanBodyPoseObservation.JointName) -> Bool {
            guard let W = joint(w, min: 0.3),
                    let E = joint(e, min: 0.2),
                    let S = joint(s, min: 0.3) else { return false }
            let H = joint(.nose) ?? joint(.neck)
            
            let wristAboveHead = H.map { W.location.y > $0.location.y + 0.00 } ?? false
            let wristAboveShoulder = W.location.y > S.location.y + 0.03
            let wristAboveElbow = W.location.y > E.location.y + 0.02
            
            let dx = W.location.x - S.location.x
            let dy = W.location.y - S.location.y
            let len = max(hypot(dx, dy), 1e-6)
            
            let upward = dy / len
            let nearHeadX = H.map { abs(W.location.x - $0.location.x) < 0.18 } ?? true
            
            return wristAboveHead || (wristAboveShoulder && wristAboveElbow && (upward > 0.5 || nearHeadX))
        }
        
        return side(.leftWrist, .leftElbow, .leftShoulder) || side(.rightWrist, .rightElbow, .rightShoulder)
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension HandsUpSnapshotSession: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error { onError?(error); return }

        guard let cg = photo.cgImageRepresentation() else {
            onError?(NSError(domain: "Camera", code: -20, userInfo: [NSLocalizedDescriptionKey: "Нет CGImage"]))
            return
        }

        let orient: CGImagePropertyOrientation = {
            if let raw = photo.metadata[kCGImagePropertyOrientation as String] as? UInt32,
               let o = CGImagePropertyOrientation(rawValue: raw) { return o }
            return self.preferredPosition == .front ? .leftMirrored : .right
        }()

        DispatchQueue.global(qos: .userInitiated).async {
            let req = VNDetectHumanBodyPoseRequest()
            let h = VNImageRequestHandler(cgImage: cg, orientation: orient, options: [:])
            do {
                try h.perform([req])
                let obs = (req.results) ?? []
                let count = obs.reduce(0) { $0 + (self.anyHandRaised($1) ? 1 : 0) }
                DispatchQueue.main.async { self.onResult?(count) }
            } catch {
                DispatchQueue.main.async { self.onError?(error) }
            }
        }
    }
}
