//
//  VoiceInputSampleView.swift
//  JustRightTranscription
//
//  Created by Nakajima on 2025/09/27.
//

import SwiftUI

struct VoiceInputSampleView: View {
    @Bindable private var voiceInput = VoiceInputService()
    @FocusState private var isTextEditorFocused: Bool
    @State private var showingAlert = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                transcriptionSection
                instructionSection
                recordingButton
                actionButtons
                statusSection
            }
            .padding()
            .onTapGesture {
                isTextEditorFocused = false
            }
            .alert("エラー", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(voiceInput.errorMessage)
            }
            .onChange(of: voiceInput.errorMessage) { _, errorMessage in
                if !errorMessage.isEmpty {
                    showingAlert = true
                }
            }
        }
    }

    private var instructionSection: some View {
        Text("マイクボタンを押して話してください")
            .font(.caption)
            .foregroundColor(.secondary)
    }

    private var transcriptionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("認識結果")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if voiceInput.isRecording {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                            .opacity(0.8)
                        Text("録音中")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }

            TextEditor(text: $voiceInput.transcribedText)
                .focused($isTextEditorFocused)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .cornerRadius(8)
                .border(.secondary, width: 1)
        }
    }
    
    private var recordingButton: some View {
        Button(action: {
            if voiceInput.isRecording {
                voiceInput.stopRecording()
            } else {
                voiceInput.startRecording()
            }
        }) {
            ZStack {
                if voiceInput.isRecording {
                    Circle()
                        .stroke(Color.red.opacity(0.3), lineWidth: 3)
                        .frame(width: 120, height: 120)
                        .scaleEffect(1.2)
                        .opacity(0.7)
                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: voiceInput.isRecording)
                }
                
                Circle()
                    .fill(voiceInput.isRecording ? Color.red : Color.blue)
                    .frame(width: 100, height: 100)
                    .shadow(color: voiceInput.isRecording ? .red.opacity(0.3) : .blue.opacity(0.3), radius: 10)
                
                Image(systemName: voiceInput.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.white)
            }
        }
        .disabled(!voiceInput.isAuthorized)
        .scaleEffect(voiceInput.isRecording ? 1.1 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: voiceInput.isRecording)
    }
    
    private var actionButtons: some View {
        HStack(spacing: 20) {
            Button("クリア") {
                voiceInput.clearText()
            }
            .buttonStyle(.bordered)
            .disabled(voiceInput.transcribedText.isEmpty)
            
            Button("コピー") {
                UIPasteboard.general.string = voiceInput.transcribedText
            }
            .buttonStyle(.borderedProminent)
            .disabled(voiceInput.transcribedText.isEmpty)
            
            Button("共有") {
                shareText()
            }
            .buttonStyle(.bordered)
            .disabled(voiceInput.transcribedText.isEmpty)
        }
    }
    
    private var statusSection: some View {
        VStack(spacing: 10) {
            if !voiceInput.isAuthorized {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("マイクと音声認識の権限が必要です")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }
            
            if !voiceInput.transcribedText.isEmpty {
                Text("文字数: \(voiceInput.transcribedText.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private func audioLevelColor(for index: Int) -> Color {
        let threshold = Float(index) / 20.0
        if voiceInput.audioLevel > threshold {
            if index < 10 {
                return .green
            } else if index < 15 {
                return .yellow
            } else {
                return .red
            }
        } else {
            return .gray.opacity(0.3)
        }
    }
    
    private func audioLevelHeight(for index: Int) -> CGFloat {
        let threshold = Float(index) / 20.0
        return voiceInput.audioLevel > threshold ? 30 : 10
    }
    
    private func shareText() {
        let activityController = UIActivityViewController(
            activityItems: [voiceInput.transcribedText],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(activityController, animated: true)
        }
    }
}

#Preview {
    VoiceInputSampleView()
}
