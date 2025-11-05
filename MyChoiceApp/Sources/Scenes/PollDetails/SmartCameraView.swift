//
//  SmartCameraView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import SwiftUI
import AVFoundation

struct CameraSnapshotView: View {
    @ObservedObject var session: HandsUpSnapshotSession
    let onCancel: () -> Void
    
    var body: some View {
        ZStack {
            CameraPreview(session: session.captureSession)
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Text(session.isRunning ? "Камера готова" : "Стартуем…")
                        .font(.footnote)
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                    Spacer()
                    Button {
                        session.toggleCamera()
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath.camera")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                
                Spacer()
                
                HStack(spacing: 24) {
                    Button("Отмена", action: onCancel)
                        .buttonStyle(.bordered)
                    Button {
                        session.shutter()
                    } label: {
                        Image(systemName: "circle.inset.filled")
                            .font(.system(size: 44, weight: .light))
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async {
                    guard ok else {
                        onCancel()
                        return
                    }
                    do {
                        try session.start()
                    } catch {
                        onCancel()
                    }
                }
            }
        }
        .onDisappear {
            session.stop()
        }
    }
}

// MARK: - CameraPreview
final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    
    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.videoGravity = .resizeAspectFill
        v.previewLayer.session = session
        return v
    }
    
    func updateUIView(_ v: PreviewView, context: Context) {
        if v.previewLayer.session !== session { v.previewLayer.session = session }
    }
}
