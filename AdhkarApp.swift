import SwiftUI

enum AdhkarSection: String, CaseIterable, Identifiable {
    case morning = "اذكار صباح"
    case evening = "اذكار المساء"
    var id: String { rawValue }
}

struct AdhkarEntry: Identifiable, Codable {
    var id = UUID()
    var text: String
    var note: String = ""
    var targetCount: Int = 1
    var currentCount: Int = 0
}

@MainActor
final class AdhkarStore: ObservableObject {
    @Published var morningEntries: [AdhkarEntry] = [] {
        didSet { save(morningEntries, key: "morning_entries_final") }
    }
    @Published var eveningEntries: [AdhkarEntry] = [] {
        didSet { save(eveningEntries, key: "evening_entries_final") }
    }

    init() {
        morningEntries = load(key: "morning_entries_final") ?? [
            AdhkarEntry(
                text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
                note: "مثال بعدد 100 — أضف أو عدّل من زر +",
                targetCount: 100,
                currentCount: 0
            ),
            AdhkarEntry(
                text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ",
                note: "ذكر صباح",
                targetCount: 1,
                currentCount: 0
            )
        ]
        eveningEntries = load(key: "evening_entries_final") ?? [
            AdhkarEntry(
                text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
                note: "مثال بعدد 100 — أضف أو عدّل من زر +",
                targetCount: 100,
                currentCount: 0
            ),
            AdhkarEntry(
                text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ",
                note: "ذكر مساء",
                targetCount: 1,
                currentCount: 0
            )
        ]
    }

    func increment(section: AdhkarSection, id: UUID) {
        update(section: section, id: id) { entry in
            if entry.currentCount < entry.targetCount {
                entry.currentCount += 1
            }
        }
    }

    func resetCount(section: AdhkarSection, id: UUID) {
        update(section: section, id: id) { entry in
            entry.currentCount = 0
        }
    }

    func resetAllCounts(section: AdhkarSection) {
        if section == .morning {
            morningEntries = morningEntries.map { var e = $0; e.currentCount = 0; return e }
        } else {
            eveningEntries = eveningEntries.map { var e = $0; e.currentCount = 0; return e }
        }
    }

    func add(to section: AdhkarSection, text: String, note: String, targetCount: Int) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let entry = AdhkarEntry(
            text: trimmed,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            targetCount: max(1, targetCount),
            currentCount: 0
        )
        if section == .morning {
            morningEntries.append(entry)
        } else {
            eveningEntries.append(entry)
        }
    }

    func delete(section: AdhkarSection, id: UUID) {
        if section == .morning {
            morningEntries.removeAll { $0.id == id }
        } else {
            eveningEntries.removeAll { $0.id == id }
        }
    }

    private func update(section: AdhkarSection, id: UUID, mutate: (inout AdhkarEntry) -> Void) {
        if section == .morning {
            guard let idx = morningEntries.firstIndex(where: { $0.id == id }) else { return }
            mutate(&morningEntries[idx])
        } else {
            guard let idx = eveningEntries.firstIndex(where: { $0.id == id }) else { return }
            mutate(&eveningEntries[idx])
        }
    }

    private func save(_ items: [AdhkarEntry], key: String) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load(key: String) -> [AdhkarEntry]? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode([AdhkarEntry].self, from: data)
    }
}

struct HomeMenuView: View {
    @StateObject private var store = AdhkarStore()

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                NavigationLink {
                    AdhkarDeckView(section: .morning, store: store)
                } label: {
                    menuButtonLabel(
                        title: AdhkarSection.morning.rawValue,
                        subtitle: "\(store.morningEntries.count) عناصر"
                    )
                }

                NavigationLink {
                    AdhkarDeckView(section: .evening, store: store)
                } label: {
                    menuButtonLabel(
                        title: AdhkarSection.evening.rawValue,
                        subtitle: "\(store.eveningEntries.count) عناصر"
                    )
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .navigationTitle("الأذكار")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func menuButtonLabel(title: String, subtitle: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title.bold())
            Text(subtitle)
                .font(.subheadline)
                .opacity(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .background(Color.accentColor)
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

struct AdhkarDeckView: View {
    let section: AdhkarSection
    @ObservedObject var store: AdhkarStore

    @State private var currentIndex = 0
    @State private var showingAddSheet = false

    private var entries: [AdhkarEntry] {
        section == .morning ? store.morningEntries : store.eveningEntries
    }

    var body: some View {
        VStack(spacing: 12) {
            if entries.isEmpty {
                ContentUnavailableView(
                    "لا توجد عناصر",
                    systemImage: "plus.circle",
                    description: Text("اضغط + لإضافة ذكر أو حديث")
                )
            } else {
                TabView(selection: $currentIndex) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        AdhkarCardView(
                            entry: entry,
                            index: index,
                            total: entries.count,
                            onTapCount: {
                                store.increment(section: section, id: entry.id)
                                if entry.currentCount + 1 == entry.targetCount,
                                   index + 1 < entries.count {
                                    withAnimation {
                                        currentIndex = index + 1
                                    }
                                }
                            },
                            onReset: {
                                store.resetCount(section: section, id: entry.id)
                            },
                            onDelete: {
                                store.delete(section: section, id: entry.id)
                                currentIndex = max(0, min(currentIndex, entries.count - 2))
                            }
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
            }
        }
        .navigationTitle(section.rawValue)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("تصفير الكل") {
                    store.resetAllCounts(section: section)
                }
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddEntryView(section: section) { text, note, targetCount in
                store.add(to: section, text: text, note: note, targetCount: targetCount)
                currentIndex = entries.count
            }
        }
    }
}

struct AdhkarCardView: View {
    let entry: AdhkarEntry
    let index: Int
    let total: Int
    let onTapCount: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void

    private var isDone: Bool {
        entry.currentCount >= entry.targetCount
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("\(index + 1) / \(total)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                if entry.targetCount > 1 {
                    Button("إعادة", action: onReset)
                        .font(.subheadline)
                }
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(entry.text)
                        .font(.title2)
                        .lineSpacing(10)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !entry.note.isEmpty {
                        Text(entry.note)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 8)
            }

            Button(action: onTapCount) {
                VStack(spacing: 4) {
                    Text(isDone ? "مكتمل" : "اضغط للعد")
                        .font(.headline)
                    Text("\(entry.currentCount) / \(entry.targetCount)")
                        .font(.title.bold().monospacedDigit())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(isDone ? Color.green : Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .disabled(isDone)
        }
        .padding(20)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 16)
        .padding(.bottom, 28)
    }
}

struct AddEntryView: View {
    let section: AdhkarSection
    let onSave: (String, String, Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var note = ""
    @State private var targetCount = 1

    var body: some View {
        NavigationStack {
            Form {
                Section("النص (ذكر أو حديث)") {
                    TextEditor(text: $text)
                        .frame(minHeight: 130)
                }
                Section("التكرار المطلوب") {
                    Stepper("العدد: \(targetCount)", value: $targetCount, in: 1...1000)
                    HStack {
                        ForEach([1, 3, 10, 33, 100], id: \.self) { preset in
                            Button("\(preset)") { targetCount = preset }
                                .buttonStyle(.bordered)
                        }
                    }
                }
                Section("ملاحظة أو المصدر (اختياري)") {
                    TextField("مثال: رواه مسلم", text: $note)
                }
            }
            .navigationTitle("إضافة إلى \(section.rawValue)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") {
                        onSave(text, note, targetCount)
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

@main
struct AdhkarApp: App {
    var body: some Scene {
        WindowGroup {
            HomeMenuView()
        }
    }
}