//
//  ContentView.swift
//  SwiftGMessages
//
//  Created by Max Weinbach on 12/6/25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: GMAppModel

    var body: some View {
        Group {
            switch model.screen {
            case .loading:
                LoadingView(status: model.connectionStatusText)
            case .needsPairing, .pairing:
                PairingRootView()
            case .ready:
                MessagesRootView()
            }
        }
        .alert("Error", isPresented: Binding(get: {
            model.errorMessage != nil
        }, set: { newValue in
            if !newValue { model.errorMessage = nil }
        })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

private struct LoadingView: View {
    let status: String

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(status.isEmpty ? "Loading..." : status)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

#Preview("App — Loading", traits: .fixedLayout(width: 980, height: 640)) {
    GMPreviewHost(model: GMPreviewData.loadingModel()) {
        ContentView()
    }
}

#Preview("App — Pairing", traits: .fixedLayout(width: 980, height: 640)) {
    GMPreviewHost(model: GMPreviewData.pairingModel()) {
        ContentView()
    }
}

#Preview("App — Ready", traits: .fixedLayout(width: 1_180, height: 760)) {
    GMPreviewHost(model: GMPreviewData.readyModel()) {
        ContentView()
    }
}

#if os(iOS)
#Preview("iPhone — Loading") {
    GMPreviewHost(model: GMPreviewData.loadingModel()) {
        ContentView()
    }
    .frame(width: 393, height: 852)
}

#Preview("iPhone — Pairing") {
    GMPreviewHost(model: GMPreviewData.pairingModel()) {
        ContentView()
    }
    .frame(width: 393, height: 852)
}

#Preview("iPhone — Inbox") {
    GMPreviewHost(model: GMPreviewData.readyModel(selectedConversationID: nil)) {
        ContentView()
    }
    .frame(width: 393, height: 852)
}
#endif
