import SwiftUI

struct ContentView: View {
    @State private var brightness = 75.0
    @State private var status = "Ready to set your Cynosa Chroma to pink."
    @State private var isApplying = false

    private let pink = Color(red: 1.0, green: 0x69 / 255.0, blue: 0xB4 / 255.0)

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(pink)
                    .frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Razer Pink").font(.title2.weight(.semibold))
                    Text("Cynosa Chroma · Static #FF69B4")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Brightness")
                    Spacer()
                    Text("\(Int(brightness))%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Slider(value: $brightness, in: 0...100, step: 1)
                    .tint(pink)
            }

            Button(action: apply) {
                HStack {
                    if isApplying { ProgressView().controlSize(.small) }
                    Text(isApplying ? "Applying…" : "Apply pink")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(pink)
            .disabled(isApplying)

            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(22)
        .frame(width: 350)
    }

    private func apply() {
        isApplying = true
        status = "Sending lighting settings…"
        let requestedBrightness = Int(brightness)
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let controller = RazerController(transport: try RazerHIDTransport())
                try controller.applyPink(brightness: requestedBrightness)
                DispatchQueue.main.async {
                    status = "Lighting commands sent for pink static at \(requestedBrightness)% brightness."
                    isApplying = false
                }
            } catch {
                DispatchQueue.main.async {
                    status = error.localizedDescription
                    isApplying = false
                }
            }
        }
    }
}
