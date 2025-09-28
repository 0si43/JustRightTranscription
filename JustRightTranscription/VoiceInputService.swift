//
//  VoiceInputService.swift
//  JustRightTranscription
//
//  Created by Nakajima on 2025/09/27.
//

import FoundationModels
import SwiftUI
import Speech
import AVFoundation

@Observable
class VoiceInputService: NSObject {
    var transcribedText = "ここに音声入力結果が表示されます"
    var isRecording = false
    var isAuthorized = false
    var errorMessage = ""
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    override init() {
        super.init()
        Task { @MainActor in
            await requestPermissions()
        }
    }
    
    @MainActor
    private func requestPermissions() async {
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        switch authStatus {
        case .authorized:
            await checkMicrophonePermission()
        case .denied, .restricted, .notDetermined:
            isAuthorized = false
            errorMessage = "音声認識の権限が必要です"
        @unknown default:
            isAuthorized = false
        }
    }
    
    @MainActor
    private func checkMicrophonePermission() async {
        isAuthorized = await AVAudioApplication.requestRecordPermission()
        if !isAuthorized {
            errorMessage = "マイクの権限が必要です"
        }
    }
    
    func startRecording() {
        guard isAuthorized else {
            errorMessage = "権限が許可されていません"
            return
        }
        
        if recognitionTask != nil {
            recognitionTask?.cancel()
            recognitionTask = nil
        }
        
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            guard let recognitionRequest = recognitionRequest else {
                throw VoiceInputError.recognitionRequestFailed
            }
            
            recognitionRequest.shouldReportPartialResults = true
            recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
                DispatchQueue.main.async {
                    if let result = result {
                        self?.transcribedText = result.bestTranscription.formattedString
                    }
                    
                // FIXME: -
                    if error != nil || result?.isFinal == true {
//                        self?.stopRecording()
                    }
                }
            }
            
            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
            }
            
            audioEngine.prepare()
            try audioEngine.start()
            
            isRecording = true
            errorMessage = ""
        } catch {
            errorMessage = "音声入力の開始に失敗しました: \(error.localizedDescription)"
        }
    }
    
    func stopRecording() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.finish()
        recognitionTask = nil
        isRecording = false
        Task {
            try? await execute()
        }
    }
    
    func clearText() {
        transcribedText = ""
        errorMessage = ""
    }
    
    func execute() async throws {
        let instruction = """
        Please format the input text for better readability according to the following instructions:
        - **Please output only the formatted text**
        - Answer in Japanese
        - Add appropriate punctuation
        - Please correct any unnatural words
        - Organize into paragraphs by topic and add line breaks at the end
        - Do not generate headings and preserve the conversational tone
        """
        
        let languageModel = SystemLanguageModel.default
        guard languageModel.isAvailable else {
            print("モデル使用不可")
            return
        }

        let session = LanguageModelSession(instructions: instruction)
        let response = try await session.respond(to: transcribedText)
        transcribedText = response.content
    }
}

enum VoiceInputError: Error, LocalizedError {
    case recognitionRequestFailed
    case audioEngineFailed
    case permissionDenied
    
    var errorDescription: String? {
        switch self {
        case .recognitionRequestFailed:
            return "音声認識リクエストの作成に失敗しました"
        case .audioEngineFailed:
            return "オーディオエンジンの開始に失敗しました"
        case .permissionDenied:
            return "音声入力の権限が拒否されました"
        }
    }
}
