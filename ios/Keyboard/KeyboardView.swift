import SwiftUI

private enum KeyboardTone: String, CaseIterable, Identifiable {
    case playful = "Playful"
    case warm = "Warm"
    case confident = "Confident"
    case witty = "Witty"

    var id: String { rawValue }
}

private enum KeyLayout {
    static let letters = [
        Array("qwertyuiop").map(String.init),
        Array("asdfghjkl").map(String.init),
        Array("zxcvbnm").map(String.init),
    ]
    static let numbers = [
        Array("1234567890").map(String.init),
        Array("@#$%&*-+=").map(String.init),
        Array("()!?:;'\"").map(String.init),
    ]
}

struct KeyboardView: View {
    let insertText: (String) -> Void
    let deleteBackward: () -> Void
    let nextKeyboard: () -> Void
    let contextBefore: () -> String

    @State private var tone: KeyboardTone = .playful
    @State private var suggestions: [String] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isUppercase = false
    @State private var isNumberLayout = false

    var body: some View {
        VStack(spacing: 7) {
            ideaBar
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .lineLimit(1)
            }
            if !suggestions.isEmpty {
                suggestionBar
            }
            keyRow(isNumberLayout ? KeyLayout.numbers[0] : KeyLayout.letters[0])
            keyRow(isNumberLayout ? KeyLayout.numbers[1] : KeyLayout.letters[1], inset: 12)
            HStack(spacing: 5) {
                specialKey(isUppercase ? "⇧" : "shift", color: .secondary) {
                    isUppercase.toggle()
                }
                keyRowContent(isNumberLayout ? KeyLayout.numbers[2] : KeyLayout.letters[2])
                specialKey("delete", color: .secondary, action: deleteBackward)
            }
            HStack(spacing: 5) {
                specialKey(isNumberLayout ? "ABC" : "123", color: .secondary) {
                    isNumberLayout.toggle()
                }
                specialKey("globe", color: .secondary, action: nextKeyboard)
                keyButton(",") { insertText(",") }
                keyButton("space", wide: true) { insertText(" ") }
                keyButton(".") { insertText(".") }
                specialKey("return", color: .accentColor) { insertText("\n") }
            }
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 6)
        .background(Color(uiColor: .secondarySystemBackground))
    }

    private var ideaBar: some View {
        HStack(spacing: 8) {
            Menu {
                ForEach(KeyboardTone.allCases) { option in
                    Button(option.rawValue) { tone = option }
                }
            } label: {
                Text(tone.rawValue)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: generateIdeas) {
                HStack(spacing: 4) {
                    if isLoading {
                        ProgressView().controlSize(.mini)
                    }
                    Text(isLoading ? "Thinking…" : "Get ideas")
                        .font(.caption.weight(.semibold))
                }
            }
            .disabled(isLoading)
        }
        .frame(height: 30)
    }

    private var suggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(suggestions.enumerated()), id: \.offset) { _, suggestion in
                    Button {
                        let preceding = contextBefore()
                        let separator = preceding.isEmpty || preceding.last?.isWhitespace == true ? "" : " "
                        insertText(separator + suggestion)
                    } label: {
                        Text(suggestion)
                            .font(.caption)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(height: 42)
    }

    private func keyRow(_ keys: [String], inset: CGFloat = 0) -> some View {
        HStack(spacing: 5) {
            Spacer(minLength: inset)
            keyRowContent(keys)
            Spacer(minLength: inset)
        }
    }

    private func keyRowContent(_ keys: [String]) -> some View {
        ForEach(keys, id: \.self) { key in
            keyButton(isUppercase ? key.uppercased() : key) {
                insertText(isUppercase ? key.uppercased() : key)
                isUppercase = false
            }
        }
    }

    private func keyButton(_ title: String, wide: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title == "space" ? "" : title)
                .font(.system(size: title.count > 1 ? 11 : 18))
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 5))
                .overlay {
                    if title == "space" {
                        Text("space")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: wide ? .infinity : nil)
    }

    private func specialKey(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if title == "globe" {
                    Image(systemName: "globe")
                } else {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }

    private func generateIdeas() {
        errorMessage = nil
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                let includeContext = SharedSettings.value(for: .includeContext) == "true"
                suggestions = try await ReplyService.generate(
                    tone: tone.rawValue,
                    context: includeContext ? String(contextBefore().suffix(1200)) : ""
                )
            } catch {
                suggestions = []
                errorMessage = error.localizedDescription
            }
        }
    }
}
