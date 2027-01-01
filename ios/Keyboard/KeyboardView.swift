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
    let hasFullAccess: Bool

    @State private var approaches: [Approach] = SharedSettings.loadApproaches().filter(\.isEnabled)
    @State private var selectedApproachID: UUID? = SharedSettings.activeApproach()?.id
    @State private var mode: ReplyMode = .reply
    @State private var suggestions: [String] = []
    @State private var screenshotState: ScreenshotState = .idle
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isUppercase = false
    @State private var properEnglish = true
    @State private var shouldCapitalizeNext = true
    @State private var customInstruction = ""
    @State private var isApproachExpanded = false
    @State private var isNumberLayout = false

    private var selectedApproach: Approach? {
        approaches.first(where: { $0.id == selectedApproachID }) ?? approaches.first
    }

    var body: some View {
        VStack(spacing: 6) {
            toolbar
            screenshotHeading
            screenshotBar
            approachDisclosure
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

    private var toolbar: some View {
        HStack(spacing: 6) {
            toolbarChip(
                isUppercase ? "🔠 Uppercase" : "🔡 Uppercase",
                isSelected: isUppercase
            ) {
                isUppercase.toggle()
            }
            toolbarChip(
                properEnglish ? "🎩 Proper English" : "Aa Proper English",
                isSelected: properEnglish
            ) {
                properEnglish.toggle()
            }
            approachMenu
        }
        .frame(height: 30)
    }

    private func toolbarChip(
        _ title: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(
                    isSelected ? Color.accentColor.opacity(0.2) : Color(uiColor: .tertiarySystemBackground),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }

    private var approachMenu: some View {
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
                Text("😊")
                Text(selectedApproach?.name ?? "Style")
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
            }
            .font(.system(size: 10, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .background(Color(uiColor: .tertiarySystemBackground), in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity)
    }

    private var screenshotHeading: some View {
        VStack(spacing: 2) {
            Text("Take a screenshot")
                .font(.system(size: 15, weight: .semibold))
            Text("Import a profile or chat screenshot to get reply ideas")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var screenshotBar: some View {
        HStack(spacing: 6) {
            Button(action: loadLatestScreenshot) {
                HStack(spacing: 7) {
                    if screenshotState == .loading {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "rectangle.stack.badge.plus")
                            .font(.system(size: 13, weight: .medium))
                    }
                    Text(screenshotButtonTitle)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled(screenshotState == .loading)
            .buttonStyle(.plain)

            if case .ready = screenshotState {
                Button(action: generateIdeas) {
                    if isLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(suggestions.isEmpty ? "Get ideas" : "More")
                            .font(.system(size: 11, weight: .semibold))
                    }
                }
                .disabled(isLoading)
                .frame(minWidth: 62)

                Button {
                    screenshotState = .idle
                    suggestions = []
                    errorMessage = nil
                    isLoading = false
                    isApproachExpanded = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 42)
    }

    private var screenshotButtonTitle: String {
        if case .loading = screenshotState { return "Reading screenshot…" }
        if case .preview = screenshotState { return "Screenshot text found" }
        if case .ready = screenshotState { return "Screenshot imported ✓" }
        return "Import latest screenshot"
    }

    private var approachDisclosure: some View {
        VStack(spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    isApproachExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                    Text("Customize approach")
                    Spacer()
                    Image(systemName: isApproachExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.semibold))
                }
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)

            if isApproachExpanded {
                VStack(spacing: 6) {
                    Picker("Mode", selection: $mode) {
                        ForEach(ReplyMode.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("e.g. Keep it short and make them laugh", text: $customInstruction)
                        .font(.caption)
                        .textFieldStyle(.roundedBorder)
                }
                .padding(.horizontal, 4)
            }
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
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(suggestions.enumerated()), id: \.offset) { _, suggestion in
                    Button {
                        insertText(suggestion)
                        SharedSettings.recordInsertion()
                    } label: {
                        Text(suggestion)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                            .frame(width: 220, height: 42, alignment: .leading)
                            .padding(.horizontal, 10)
                            .background(Color.blue, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(height: 52)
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
                insertKey(key)
            }
        }
    }

    private func insertKey(_ key: String) {
        let shouldUppercase = isUppercase || (properEnglish && shouldCapitalizeNext)
        insertText(shouldUppercase ? key.uppercased() : key)
        shouldCapitalizeNext = properEnglish && [".", "!", "?"].contains(key)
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
        suggestions = []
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
        guard case .ready(let screenshotText) = screenshotState else {
            errorMessage = "Take a screenshot, tap “Use latest screenshot”, then confirm its text before generating ideas."
            return
        }
        guard hasFullAccess else {
            errorMessage = ScreenshotOCRError.fullAccessRequired.localizedDescription
            return
        }
        errorMessage = nil
        suggestions = []
        isLoading = true
        var approach = approach
        let instruction = customInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
        if !instruction.isEmpty {
            approach.instructions = instruction
        }
        if properEnglish {
            approach.instructions = [
                approach.instructions,
                "Use standard spelling, grammar, capitalization, and natural punctuation.",
            ]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        }

        Task {
            defer { isLoading = false }
            do {
                suggestions = try await ReplyService.generate(
                    mode: mode,
                    approach: approach,
                    aboutMe: SharedSettings.loadAboutMe(),
                    length: SharedSettings.loadReplyLength(),
                    screenshotText: screenshotText
                )
                SharedSettings.recordGeneration()
            } catch {
                suggestions = []
                errorMessage = error.localizedDescription
            }
        }
    }
}
