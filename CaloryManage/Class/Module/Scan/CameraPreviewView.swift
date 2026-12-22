//
//  CameraPreviewView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import AVFoundation
import SnapKit
import UIKit

/// 会话在专用串行队列上启动 / 停止，避免阻塞主线程
nonisolated final class CaptureController: @unchecked Sendable {

    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "BurnLog.Capture")

    /// 无可用摄像头（如模拟器）时返回 false
    func configure() -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return false }
        session.beginConfiguration()
        session.sessionPreset = .photo
        session.addInput(input)
        session.commitConfiguration()
        return true
    }

    func start() {
        queue.async { [self] in
            if !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }
}

/// 相机预览
final class CameraPreviewView: UIView {

    enum State {
        case preview
        /// 模拟器或设备不可用
        case unavailable
        case denied
    }

    private let controller = CaptureController()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private let placeholder = UILabel(text: "🍝", font: .systemFont(ofSize: 120), alignment: .center)
    private(set) var state: State = .unavailable
    var onStateChange: ((State) -> Void)?

    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor(hex: 0x1C1C1E)
        addSubview(placeholder)
        placeholder.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
    }

    /// 检查权限并启动预览
    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                if granted { startSession() } else { update(.denied) }
            }
        default:
            update(.denied)
        }
    }

    func stop() {
        controller.stop()
    }

    private func startSession() {
        if previewLayer == nil {
            guard controller.configure() else {
                update(.unavailable)
                return
            }
            let layer = AVCaptureVideoPreviewLayer(session: controller.session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = bounds
            self.layer.insertSublayer(layer, at: 0)
            previewLayer = layer
        }
        placeholder.isHidden = true
        controller.start()
        update(.preview)
    }

    private func update(_ newState: State) {
        state = newState
        placeholder.isHidden = newState == .preview
        onStateChange?(newState)
    }
}
