import SwiftUI
import UIKit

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

private enum ScreenshotState: Equatable {
    case idle
    case loading
    /// OCR text waiting for the user to confirm it.
    case preview(String)
    /// Confirmed text that will be sent on the next "Get ideas" tap.
    case ready(String)
}

struct KeyboardView: View {
    let insertText: (String) -> Void
    let deleteBackward: () -> Void
    let nextKeyboard: () -> Void
    let contextBefore: () -> String
    let hasFullAccess: Bool

    @State private var approaches: [Approach] = SharedSettings.loadApproaches().filter(\.isEnabled)
    @State private var selectedApproachID: UUID? = SharedSettings.activeApproach()?.id
    @State private var mode: ReplyMode = .reply
    @State private var suggestions: [String] = []
    @State private var screenshotState: ScreenshotState = .idle
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isUppercase = false
    @State private var customInstruction = ""
    @State private var isNumberLayout = false

    private var selectedApproach: Approach? {
        approaches.first(where: { $0.id == selectedApproachID }) ?? approaches.first
    }

    var body: some View {
        VStack(spacing: 6) {
            ideaBar
            HStack(spacing: 6) {
                Image(systemName: "pencil")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                TextField("keep it short and make her laugh", text: $customInstruction)
                    .font(.caption)
                    .textFieldStyle(.roundedBorder)
                if !customInstruction.isEmpty {
                    Button { customInstruction = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
            }
            .frame(height: 30)
            screenshotBar
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            screenshotPreview
            if !suggestions.isEmpty {
                suggestionBar
            }
            keyRow(isNumberLayout ? KeyLayout.numbers[0] : KeyLayout.letters[0])
            keyRow(isNumberLayout ? KeyLayout.numbers[1] : KeyLayout.letters[1], inset: 14)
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
        .onAppear(perform: reloadApproaches)
    }

    // MARK: - Top bars

    private var ideaBar: some View {
        HStack(spacing: 8) {
            Menu {
                if approaches.isEmpty {
                    Text("No approaches enabled")
                }
                ForEach(approaches) { approach in
                    Button {
                        selectedApproachID = approach.id
                        SharedSettings.selectedApproachID = approach.id
                    } label: {
                        if approach.id == selectedApproach?.id {
                            Label(approach.name, systemImage: "checkmark")
                        } else {
                            Text(approach.name)
                        }
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "wand.and.stars")
                    Text(selectedApproach?.name ?? "Approach")
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                }
                .font(.caption.weight(.semibold))
            }

            Picker("Mode", selection: $mode) {
                ForEach(ReplyMode.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 150)

            Spacer()

            Button(action: generateIdeas) {
                HStack(spacing: 4) {
                    if isLoading {
                        ProgressView().controlSize(.mini)
                    }
                    Text(isLoading ? "Thinking…" : (suggestions.isEmpty ? "Get ideas" : "Generate more"))
                        .font(.caption.weight(.semibold))
                }
            }
            .disabled(isLoading || selectedApproach == nil)
        }
        .frame(height: 32)
    }

    private var screenshotBar: some View {
        HStack(spacing: 8) {
            Button(action: loadLatestScreenshot) {
                HStack(spacing: 4) {
                    if screenshotState == .loading {
                        ProgressView().controlSize(.mini)
                    } else {
                        Image(systemName: "camera.viewfinder")
                    }
                    Text(screenshotButtonTitle)
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                }
            }
            .disabled(screenshotState == .loading)

            Spacer()

            if case .ready = screenshotState {
                Button("Clear") { screenshotState = .idle }
                    .font(.caption)
            }
        }
        .frame(height: 26)
    }

    private var screenshotButtonTitle: String {
        switch screenshotState {
        case .idle: return "Use latest screenshot"
        case .loading: return "Reading screenshot…"
        case .preview: return "Screenshot text found"
        case .ready: return "Screenshot text ready ✓"
        }
    }

    @ViewBuilder
    private var screenshotPreview: some View {
        if case .preview(let text) = screenshotState {
            VStack(alignment: .leading, spacing: 6) {
                Text("Text found in your latest screenshot — use it for ideas?")
                    .font(.caption2.weight(.semibold))
                ScrollView {
                    Text(text)
                        .font(.caption2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 54)
                HStack(spacing: 12) {
                    Button("Use this text") {
                        screenshotState = .ready(text)
                    }
                    .font(.caption.weight(.semibold))
                    Button("Discard") {
                        screenshotState = .idle
                    }
                    .font(.caption)
                    Spacer()
                    Text("Image stays on your phone")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(8)
            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private var suggestionBar: some View {
        VStack(spacing: 6) {
            ForEach(Array(suggestions.enumerated()), id: \.offset) { _, suggestion in
                Button {
                    let preceding = contextBefore()
                    let separator = preceding.isEmpty || preceding.last?.isWhitespace == true ? "" : " "
                    insertText(separator + suggestion)
                    SharedSettings.recordInsertion()
                } label: {
                    Text(suggestion)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Keys (native iPhone keyboard look, adapts to light/dark)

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
                .font(.system(size: title.count > 1 ? 11 : 20))
                .foregroundStyle(Color.primary)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 5))
                .shadow(color: Color.black.opacity(0.18), radius: 0.5, y: 1)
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
            .foregroundStyle(Color.primary)
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(color.opacity(0.22), in: RoundedRectangle(cornerRadius: 5))
            .shadow(color: Color.black.opacity(0.18), radius: 0.5, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func reloadApproaches() {
        approaches = SharedSettings.loadApproaches().filter(\.isEnabled)
        if selectedApproach == nil {
            selectedApproachID = approaches.first?.id
        }
    }

    private func loadLatestScreenshot() {
        errorMessage = nil
        screenshotState = .loading
        Task {
            do {
                let text = try await ScreenshotOCRService.latestScreenshotText(hasFullAccess: hasFullAccess)
                screenshotState = .preview(text)
            } catch {
                screenshotState = .idle
                errorMessage = error.localizedDescription
            }
        }
    }

    private func generateIdeas() {
        guard let approach = selectedApproach else {
            errorMessage = "Enable at least one approach in the Cupidz app."
            return
        }
        guard hasFullAccess else {
            errorMessage = ScreenshotOCRError.fullAccessRequired.localizedDescription
            return
        }
        errorMessage = nil
        isLoading = true
        var approach = approach
        let instruction = customInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
        if !instruction.isEmpty {
            approach.instructions = instruction
        }

        let context: String
        if case .ready(let screenshotText) = screenshotState {
            context = screenshotText
        } else if SharedSettings.includeNearbyContext {
            context = String(contextBefore().suffix(4000))
        } else {
            context = ""
        }

        Task {
            defer { isLoading = false }
            do {
                suggestions = try await ReplyService.generate(
                    mode: mode,
                    approach: approach,
                    aboutMe: SharedSettings.loadAboutMe(),
                    length: SharedSettings.loadReplyLength(),
                    context: context
                )
                SharedSettings.recordGeneration()
            } catch {
                suggestions = []
                errorMessage = error.localizedDescription
            }
        }
    }
}
