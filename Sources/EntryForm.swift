import SwiftUI

struct EntryForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let wallet: Wallet
    let existing: Entry?

    @State private var type: EntryType
    @State private var amountText: String
    @State private var category: String
    @State private var note: String
    @State private var date: Date
    @State private var confirmDelete = false
    @FocusState private var amountFocused: Bool

    init(wallet: Wallet, type: EntryType, existing: Entry?) {
        self.wallet = wallet
        self.existing = existing
        let startType = existing?.type ?? type
        _type = State(initialValue: startType)
        _amountText = State(initialValue: existing.map { Fmt.plainNumber($0.amount) } ?? "")
        _category = State(initialValue: existing?.category ?? Categories.list(for: startType)[0])
        _note = State(initialValue: existing?.note ?? "")
        _date = State(initialValue: existing?.date ?? Date())
    }

    private var amount: Double? {
        let cleaned = amountText
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleaned)
    }

    private var canSave: Bool {
        guard let a = amount else { return false }
        return a > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("ধরন", selection: $type) {
                        ForEach(EntryType.allCases) { t in
                            Text(t.title).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("পরিমাণ (\(wallet.code))") {
                    HStack {
                        Text(wallet.symbol)
                            .font(.title2.bold())
                            .foregroundStyle(Color.secondary)
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title2.bold())
                            .focused($amountFocused)
                    }
                }

                Section("ক্যাটাগরি") {
                    Picker("ক্যাটাগরি", selection: $category) {
                        ForEach(categoryOptions, id: \.self) { c in
                            Text(c).tag(c)
                        }
                    }
                }

                Section("বিস্তারিত") {
                    TextField("নোট (ঐচ্ছিক) — যেমন: KFC, Grab, মা-কে পাঠানো", text: $note)
                    DatePicker("তারিখ", selection: $date, displayedComponents: [.date])
                }

                if existing != nil {
                    Section {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("এই এন্ট্রি মুছে ফেলুন", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? (type == .fund ? "ফান্ড যোগ" : "খরচ যোগ") : "এডিট করুন")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("বাতিল") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("সেভ") { save() }
                        .bold()
                        .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { amountFocused = false }
                }
            }
            .onChange(of: type) { newType in
                let list = Categories.list(for: newType)
                if !list.contains(category) {
                    category = list[0]
                }
            }
            .onAppear {
                if existing == nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        amountFocused = true
                    }
                }
            }
            .alert("মুছে ফেলবেন?", isPresented: $confirmDelete) {
                Button("মুছুন", role: .destructive) {
                    if let e = existing { store.delete(e) }
                    dismiss()
                }
                Button("না", role: .cancel) {}
            } message: {
                Text("এই এন্ট্রিটা স্থায়ীভাবে মুছে যাবে।")
            }
        }
    }

    private var categoryOptions: [String] {
        var list = Categories.list(for: type)
        if !list.contains(category) { list.insert(category, at: 0) }
        return list
    }

    private func save() {
        guard let a = amount, a > 0 else { return }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if var e = existing {
            e.type = type
            e.amount = a
            e.category = category
            e.note = trimmedNote
            e.date = date
            store.update(e)
        } else {
            store.add(Entry(wallet: wallet, type: type, amount: a, category: category, note: trimmedNote, date: date))
        }
        dismiss()
    }
}
