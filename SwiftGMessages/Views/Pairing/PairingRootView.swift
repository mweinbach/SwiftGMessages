import SwiftUI

#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

struct PairingRootView: View {
    @EnvironmentObject private var model: GMAppModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            IMStyle.chatBackground.ignoresSafeArea()

            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        VStack(spacing: 6) {
                    Image(systemName: "message.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(IMStyle.outgoingBubble)

                    Text("Swift Google Messages")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))

                    Text("Pair your phone to start syncing conversations.")
                        .foregroundStyle(.secondary)
                }

                Group {
                    if let url = model.pairingQRCodeURL, !url.isEmpty {
                        QRCodeView(text: url)
                            .frame(width: qrCodeSize, height: qrCodeSize)
                            .padding(12)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(.secondary.opacity(0.12))
                            }
                            .accessibilityElement()
                            .accessibilityLabel("Pairing QR code")
                            .accessibilityHint("Scan this code with the Google Messages app on your phone.")

                        VStack(spacing: 10) {
                            Label("Pairing link ready", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)

                            HStack(spacing: 12) {
                                Button {
                                    copyToClipboard(url)
                                } label: {
                                    Label("Copy Link", systemImage: "doc.on.doc")
                                }

                                Button {
                                    if let pairingURL = URL(string: url) {
                                        openURL(pairingURL)
                                    }
                                } label: {
                                    Label("Open Link", systemImage: "arrow.up.forward.app")
                                }
                            }
                        }
                        .frame(maxWidth: 560)
                    } else {
                        VStack(spacing: 12) {
                            Text("Not paired")
                                .font(.headline)
                            #if os(iOS)
                            Text("Tap Start Pairing, then scan the QR code in the Google Messages app on your phone.")
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 560)
                            #else
                            Text("Click Start Pairing, then scan the QR code in the Google Messages app on your phone.")
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 560)
                            #endif

                            Button {
                                Task { await model.startPairing() }
                            } label: {
                                Text("Start Pairing")
                                    .frame(minWidth: 160)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(IMStyle.outgoingBubble)
                            .controlSize(.large)
                        }
                    }
                }

                if !model.pairingStatusText.isEmpty {
                    Text(model.pairingStatusText)
                        .foregroundStyle(.secondary)
                }
                    }
                    .padding(horizontalSizeClass == .compact ? 16 : 28)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: proxy.size.height)
                }
            }
        }
    }

    private var qrCodeSize: CGFloat {
        horizontalSizeClass == .compact ? 220 : 270
    }

    private func copyToClipboard(_ string: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
        #elseif os(iOS)
        UIPasteboard.general.string = string
        #endif
    }
}

#Preview("Pairing — Welcome", traits: .fixedLayout(width: 900, height: 680)) {
    GMPreviewHost(model: GMPreviewData.needsPairingModel()) {
        PairingRootView()
    }
}

#Preview("Pairing — QR Code", traits: .fixedLayout(width: 900, height: 760)) {
    GMPreviewHost(model: GMPreviewData.pairingModel()) {
        PairingRootView()
    }
}

#if os(iOS)
#Preview("iPhone — Pairing QR") {
    GMPreviewHost(model: GMPreviewData.pairingModel()) {
        PairingRootView()
    }
    .frame(width: 393, height: 852)
}
#endif
