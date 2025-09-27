//
//  ContentView.swift
//  JustRightTranscription
//
//  Created by Nakajima on 2025/09/27.
//

import SwiftUI

struct ContentView: View {
    @State private var isPlaying = false
    var body: some View {
        Button(action: {
             isPlaying.toggle()
         }) {
             Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                 .font(.title)
                 .foregroundColor(.blue)
         }
         .frame(width: 60, height: 60)
         .background(Color.blue.opacity(0.1))
         .clipShape(Circle())
    }
}

#Preview {
    ContentView()
}
