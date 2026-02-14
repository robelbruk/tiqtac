//
//  TranscriptionProgressView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI

struct TranscriptionProgressView: View {
    let progress: Double
    let message: String

    var body: some View {
        VStack(spacing: 24) {
            // Icon
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 8)
                    .frame(width: 100, height: 100)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: progress)

                Image(systemName: "waveform")
                    .font(.system(size: 40))
                    .foregroundStyle(.blue)
            }

            // Progress percentage
            Text("\(Int(progress * 100))%")
                .font(.title)
                .fontWeight(.semibold)

            // Message
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            // Spinner
            ProgressView()
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

#Preview {
    TranscriptionProgressView(
        progress: 0.65,
        message: "Transcribing audio... This may take a few minutes."
    )
    .frame(width: 400, height: 400)
}
