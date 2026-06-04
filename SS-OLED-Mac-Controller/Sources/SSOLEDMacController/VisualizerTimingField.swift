import SwiftUI

struct VisualizerTimingField: View {
    let title: String
    @Binding private var milliseconds: Double
    @FocusState private var isFocused: Bool
    @State private var text: String

    init(_ title: String, milliseconds: Binding<Double>) {
        self.title = title
        self._milliseconds = milliseconds
        self._text = State(initialValue: Self.displayText(for: milliseconds.wrappedValue))
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
            TextField(title, text: $text)
                .textFieldStyle(.roundedBorder)
                .frame(width: 62)
                .focused($isFocused)
                .onChange(of: text) { newValue in
                    guard !newValue.isEmpty, let parsed = Self.parseMilliseconds(newValue) else {
                        return
                    }
                    milliseconds = Self.clampMilliseconds(parsed)
                }
                .onChange(of: isFocused) { focused in
                    if !focused {
                        commit()
                    }
                }
                .onSubmit {
                    commit()
                }
            Text("ms")
                .foregroundStyle(.secondary)
        }
    }

    private func commit() {
        if let parsed = Self.parseMilliseconds(text) {
            milliseconds = Self.clampMilliseconds(parsed)
        }
        text = Self.displayText(for: milliseconds)
    }

    private static func parseMilliseconds(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "ms", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty else {
            return nil
        }
        return Double(cleaned)
    }

    private static func displayText(for milliseconds: Double) -> String {
        String(Int(milliseconds.rounded()))
    }

    private static func clampMilliseconds(_ milliseconds: Double) -> Double {
        min(max(milliseconds, 5), 1000)
    }
}
