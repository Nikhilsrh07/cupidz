import SwiftUI

struct ApproachesView: View {
    @State private var approaches: [Approach] = SharedSettings.loadApproaches()
    @State private var editingApproach: Approach?
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach($approaches) { $approach in
                        HStack(spacing: 12) {
                          Button {
                            editingApproach = approach
                          } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(approach.name)
                                    .font(.headline)
                                    .foregroundStyle(approach.isEnabled ? Color.primary : Color.secondary)
                                Text("Flirt \(approach.flirtiness) · Humor \(approach.humor) · Formal \(approach.formality)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !approach.instructions.isEmpty {
                                    Text(approach.instructions)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                          }
                          .buttonStyle(.plain)
                            Toggle("", isOn: $approach.isEnabled)
                                .labelsHidden()
                                .onChange(of: approach.isEnabled) { _ in save() }
                        }
                    }
                    .onMove { offsets, destination in
                        approaches.move(fromOffsets: offsets, toOffset: destination)
                        save()
                    }
                    .onDelete { offsets in
                        approaches.remove(atOffsets: offsets)
                        save()
                    }
                } footer: {
                    Text("Approaches appear in this order in the keyboard. Tap one to edit it, drag to reorder in Edit mode, or switch it off to hide it from the keyboard. Keep at least one enabled.")
                }
            }
            .navigationTitle("Approaches")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isAdding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add approach")
                }
            }
            .sheet(item: $editingApproach) { approach in
                ApproachEditorView(approach: approach) { updated in
                    if let index = approaches.firstIndex(where: { $0.id == updated.id }) {
                        approaches[index] = updated
                    }
                    save()
                }
            }
            .sheet(isPresented: $isAdding) {
                ApproachEditorView(
                    approach: Approach(name: "", instructions: "", flirtiness: 5, humor: 5, formality: 3)
                ) { newApproach in
                    approaches.append(newApproach)
                    save()
                }
            }
            .onAppear { approaches = SharedSettings.loadApproaches() }
        }
    }

    private func save() {
        SharedSettings.saveApproaches(approaches)
    }
}

struct ApproachEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Approach
    let onSave: (Approach) -> Void

    init(approach: Approach, onSave: @escaping (Approach) -> Void) {
        _draft = State(initialValue: approach)
        self.onSave = onSave
    }

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Playful, Bold, Soft Launch", text: $draft.name)
                        .autocorrectionDisabled()
                }
                Section("Style instructions") {
                    TextEditor(text: $draft.instructions)
                        .frame(minHeight: 90)
                    Text("Describe how this approach should sound. Suggestions stay friendly and non-explicit regardless of instructions.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Dials") {
                    ScoreRow(title: "Flirtiness", value: $draft.flirtiness)
                    ScoreRow(title: "Humor", value: $draft.humor)
                    ScoreRow(title: "Formality", value: $draft.formality)
                }
                Section {
                    Toggle("Enabled in keyboard", isOn: $draft.isEnabled)
                }
            }
            .navigationTitle(draft.name.isEmpty ? "New approach" : draft.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var saved = draft
                        saved.name = String(saved.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
                        saved.instructions = String(saved.instructions.prefix(500))
                        onSave(saved)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

struct ScoreRow: View {
    let title: String
    @Binding var value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(value)/10").foregroundStyle(.secondary)
            }
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = Int($0.rounded()) }
                ),
                in: 0...10,
                step: 1
            )
        }
    }
}
