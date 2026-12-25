import Foundation
import AVFoundation
import SwiftUI
import Combine
import UIKit

/// 相机底层：AVFoundation 拍照/录像 + 加密入库 + 黑屏/伪装场景共用接口。
/// 与 UI 的约定：CameraMode（见 Features/CameraUI/CameraView.swift）、CameraPreviewView(session:)。
final class CameraViewModel: NSObject, ObservableObject {
    @Published var previewSession: AVCaptureSession?
    @Published var isRecording: Bool = false
    @Published var recordingTime: TimeInterval = 0
    @Published var currentMode: CameraMode = .photoNormal
    @Published var resolution: String = "720P"
    @Published var fps: Int = 30
    @Published var isFrontCamera: Bool = false
    @Published var errorMessage: String?
    @Published var blackScreenActive: Bool = false

    var resolutionLabel: String { resolution }
    var fpsLabel: String { "\(fps)fps" }

    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var videoInput: AVCaptureDeviceInput?
    private var currentDevice: AVCaptureDevice?
    private var timer: AnyCancellable?
    private var cancellables = Set<AnyCancellable>()
    private var isConfigured = false
    private var flashOn = false
    private var recordingEncrypted = false
    private let sessionQueue = DispatchQueue(label: "vaultcam.camera.session")

    static let resolutions = ["288P", "480P", "720P", "720Px", "2K", "4K"]
    static let fpsList = [30, 60, 120, 240]

    override init() {
        super.init()
        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.handleBackground() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.handleForeground() }
            .store(in: &cancellables)
    }

    // MARK: - 会话

    func setupSession() {
        if isConfigured {
            startSession()
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted { self?.configureSession() }
                    else { self?.errorMessage = "没有相机权限，请到系统设置里开启" }
                }
            }
        default:
            errorMessage = "没有相机权限，请到系统设置里开启"
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        if session.canSetSessionPreset(.high) { session.sessionPreset = .high }
        let pos: AVCaptureDevice.Position = isFrontCamera ? .front : .back
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: pos)
                ?? AVCaptureDevice.default(for: .video) else {
            errorMessage = "无法访问相机"
            session.commitConfiguration()
            return
        }
        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) {
                session.addInput(input)
                videoInput = input
                currentDevice = device
            }
        } catch {
            errorMessage = "配置相机失败: \(error.localizedDescription)"
        }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        if session.canAddOutput(movieOutput) { session.addOutput(movieOutput) }
        session.commitConfiguration()
        isConfigured = true
        previewSession = session
        applyResolutionPreset()
        applyFrameRate()
        startSession()
    }

    private func startSession() {
        let s = session
        sessionQueue.async {
            if !s.isRunning { s.startRunning() }
        }
    }

    private func stopSession() {
        let s = session
        sessionQueue.async {
            if s.isRunning { s.stopRunning() }
        }
    }

    func handleBackground() {
        if isRecording { stopRecording() }
        stopSession()
    }

    func handleForeground() {
        if isConfigured, previewSession != nil, !blackScreenActive {
            startSession()
        }
    }

    // MARK: - 模式 / 参数

    func setMode(_ mode: CameraMode) {
        currentMode = mode
        blackScreenActive = (mode == .blackPhoto || mode == .blackVideo)
        let wantFront: Bool
        switch mode {
        case .selfieVideoNormal, .selfieVideoEncrypted, .selfieBurst: wantFront = true
        default: wantFront = false
        }
        if wantFront != isFrontCamera {
            switchCamera()
        }
        if mode == .slowMotion120 { setFPS(120) }
        if mode == .slowMotion240 { setFPS(240) }
    }

    func exitBlackScreen() {
        blackScreenActive = false
        if currentMode == .blackPhoto || currentMode == .blackVideo {
            currentMode = .photoNormal
        }
    }

    func switchCamera() {
        isFrontCamera.toggle()
        guard isConfigured else { return }
        let wantFront = isFrontCamera
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: wantFront ? .front : .back) else {
            isFrontCamera.toggle()
            return
        }
        session.beginConfiguration()
        if let old = videoInput { session.removeInput(old) }
        if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
            session.addInput(input)
            videoInput = input
            currentDevice = device
        }
        session.commitConfiguration()
        applyFrameRate()
    }

    func toggleResolution() {
        if let idx = Self.resolutions.firstIndex(of: resolution) {
            resolution = Self.resolutions[(idx + 1) % Self.resolutions.count]
        } else {
            resolution = "720P"
        }
        applyResolutionPreset()
    }

    func setResolution(_ value: String) {
        if Self.resolutions.contains(value) { resolution = value; applyResolutionPreset() }
    }

    private func applyResolutionPreset() {
        guard isConfigured else { return }
        let preset: AVCaptureSession.Preset
        switch resolution {
        case "288P", "480P": preset = .medium
        case "720P", "720Px": preset = .hd1280x720
        case "2K": preset = session.canSetSessionPreset(.hd4K3840x2160) ? .hd4K3840x2160 : .hd1920x1080
        case "4K": preset = .hd4K3840x2160
        default: preset = .high
        }
        session.beginConfiguration()
        if session.canSetSessionPreset(preset) {
            session.sessionPreset = preset
        } else if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }
        session.commitConfiguration()
    }

    func toggleFPS() {
        if let idx = Self.fpsList.firstIndex(of: fps) {
            setFPS(Self.fpsList[(idx + 1) % Self.fpsList.count])
        } else {
            setFPS(30)
        }
    }

    func setFPS(_ value: Int) {
        fps = value
        applyFrameRate()
    }

    private func applyFrameRate() {
        guard let device = currentDevice else { return }
        let target = Double(fps)
        let supported = device.activeFormat.videoSupportedFrameRateRanges.contains {
            $0.minFrameRate <= target && target <= $0.maxFrameRate
        }
        guard supported, (try? device.lockForConfiguration()) != nil else { return }
        let duration = CMTime(value: 1, timescale: CMTimeScale(max(1, fps)))
        device.activeVideoMinFrameDuration = duration
        device.activeVideoMaxFrameDuration = duration
        device.unlockForConfiguration()
    }

    func setFlash(_ on: Bool) {
        flashOn = on
        guard let device = currentDevice, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }

    // MARK: - 拍照 / 录像

    func capturePhoto() {
        if !isConfigured { setupSession() }
        let settings = AVCapturePhotoSettings()
        if flashOn, let device = currentDevice, device.hasFlash {
            settings.flashMode = .on
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    /// 兼容旧接口
    func triggerPhoto() { capturePhoto() }

    func startRecording() {
        guard !isRecording else { return }
        if !isConfigured { setupSession() }
        guard movieOutput.isRecording == false else { return }
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".mov")
        recordingEncrypted = needsEncryptedSave()
        movieOutput.startRecording(to: temp, recordingDelegate: self)
        isRecording = true
        recordingTime = 0
        startTimer()
    }

    func stopRecording() {
        guard isRecording else { return }
        movieOutput.stopRecording()
        isRecording = false
        timer?.cancel()
        timer = nil
    }

    func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    private func startTimer() {
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, self.isRecording else { return }
                self.recordingTime += 1
            }
    }

    private func needsEncryptedSave() -> Bool {
        switch currentMode {
        case .videoNormal, .selfieVideoNormal, .slowMotion120, .slowMotion240:
            return DisguiseRouter.shared.scene != nil
        default:
            return true
        }
    }
}

extension CameraViewModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            DispatchQueue.main.async { self.errorMessage = "拍照失败: \(error.localizedDescription)" }
            return
        }
        guard let data = photo.fileDataRepresentation() else { return }
        let encrypt: Bool
        switch currentMode {
        case .photoNormal: encrypt = DisguiseRouter.shared.scene != nil
        default: encrypt = true
        }
        DispatchQueue.main.async {
            VaultStore.shared.savePhoto(data: data, toVault: encrypt)
        }
    }
}

extension CameraViewModel: AVCaptureFileOutputRecordingDelegate {
    // Xcode 26/27 SDK 新签名：from connections: [AVCaptureConnection]
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        finishRecording(at: outputFileURL, error: error)
    }

    // 兼容旧签名（老系统回调）
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connection: AVCaptureConnection, error: Error?) {
        finishRecording(at: outputFileURL, error: error)
    }

    private func finishRecording(at outputFileURL: URL, error: Error?) {
        DispatchQueue.main.async {
            self.isRecording = false
            self.timer?.cancel()
            self.timer = nil
            self.recordingTime = 0
            if let error {
                self.errorMessage = "录像失败: \(error.localizedDescription)"
                try? FileManager.default.removeItem(at: outputFileURL)
                return
            }
            VaultStore.shared.saveVideo(tempURL: outputFileURL, toVault: self.recordingEncrypted)
        }
    }
}
