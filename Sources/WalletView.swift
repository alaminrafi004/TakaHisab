import SwiftUI

struct MonthGroup: Identifiable {
    let month: Date
    let items: [Entry]
    var id: Date { month }
}

enum EntryFilter: String, CaseIterable, Identifiable {
    case all, fund, expense
    var id: String { rawValue }
    var title: String {
        switch self {
        case .all: return "সব"
        case .fund: return "ফান্ড"
        case .expense: return "খরচ"
        }
    }
}

enum EntrySheet: Identifiable {
    case add(EntryType)
    case edit(Entry)

    var id: String {
        switch self {
        case .add(let t): return "add-\(t.rawValue)"
        case .edit(let e): return "edit-\(e.id.uuidString)"
        }
    }
}

struct WalletView: View {
    @EnvironmentObject var store: Store
    let wallet: Wallet

    @State private var sheet: EntrySheet?
    @State private var filter: EntryFilter = .all

    private var walletEntries: [Entry] { store.entries(for: wallet) }

    private var filtered: [Entry] {
        switch filter {
        case .all: return walletEntries
        case .fund: return walletEntries.filter { $0.type == .fund }
        case .expense: return walletEntries.filter { $0.type == .expense }
        }
    }

    private var groups: [MonthGroup] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filtered) { (e: Entry) -> Date in
            cal.date(from: cal.dateComponents([.year, .month], from: e.date)) ?? e.date
        }
        return dict
            .map { MonthGroup(month: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.month > $1.month }
    }

    var body: some View {
        NavigationStack {
            List {
                // ব্যালেন্স কার্ড
                Section {
                    SummaryCard(
                        wallet: wallet,
                        balance: store.balance(wallet),
                        fund: store.totalFund(wallet),
                        expense: store.totalExpense(wallet),
                        month: store.monthExpense(wallet)
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                // বাটন
                Section {
                    HStack(spacing: 12) {
                        ActionButton(title: "ফান্ড যোগ", icon: "plus.circle.fill", color: Color.green) {
                            sheet = .add(.fund)
                        }
                        ActionButton(title: "খরচ যোগ", icon: "minus.circle.fill", color: Color.red) {
                            sheet = .add(.expense)
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                if walletEntries.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("শুরু করুন 👋")
                                .font(.headline)
                            Text("প্রথমে আপনার কাছে এখন যত \(wallet.code) আছে, সেটা \"ফান্ড যোগ\" দিয়ে \"শুরুর ফান্ড\" হিসেবে যোগ করুন। তারপর প্রতিটা খরচ \"খরচ যোগ\" দিয়ে লিখে রাখুন — ব্যালেন্স নিজে থেকে হিসাব হবে।")
                                .font(.subheadline)
                                .foregroundStyle(Color.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                } else {
                    // এই মাসের ক্যাটাগরি হিসাব
                    let breakdown = store.monthCategoryBreakdown(wallet)
                    if !breakdown.isEmpty {
                        Section("এই মাসের খরচ — ক্যাটাগরি") {
                            let maxValue = breakdown.first?.total ?? 1
                            ForEach(breakdown) { item in
                                CategoryBar(name: item.name,
                                            value: item.total,
                                            fraction: maxValue > 0 ? item.total / maxValue : 0,
                                            wallet: wallet)
                            }
                        }
                    }

                    Section {
                        Picker("ফিল্টার", selection: $filter) {
                            ForEach(EntryFilter.allCases) { f in
                                Text(f.title).tag(f)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .listRowBackground(Color.clear)

                    ForEach(groups) { group in
                        Section {
                            ForEach(group.items) { entry in
                                EntryRow(entry: entry)
                                    .onTapGesture { sheet = .edit(entry) }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.delete(entry)
                                        } label: {
                                            Label("মুছুন", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            MonthHeader(group: group, wallet: wallet)
                        }
                    }

                    if groups.isEmpty {
                        Section {
                            Text("এই ফিল্টারে কোনো এন্ট্রি নেই")
                                .foregroundStyle(Color.secondary)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(wallet.title)
            .sheet(item: $sheet) { kind in
                switch kind {
                case .add(let t):
                    EntryForm(wallet: wallet, type: t, existing: nil)
                case .edit(let e):
                    EntryForm(wallet: wallet, type: e.type, existing: e)
                }
            }
        }
    }
}

// MARK: - Components

struct SummaryCard: View {
    let wallet: Wallet
    let balance: Double
    let fund: Double
    let expense: Double
    let month: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("বর্তমান ব্যালেন্স")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                Spacer()
                Text(wallet.code)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Capsule())
                    .foregroundStyle(Color.white)
            }

            Text(Fmt.money(balance, wallet))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(balance < 0 ? Color(red: 1.0, green: 0.8, blue: 0.8) : Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            HStack(alignment: .top) {
                stat("মোট ফান্ড", fund)
                Spacer()
                stat("মোট খরচ", expense)
                Spacer()
                stat("এই মাসে খরচ", month)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: wallet.gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func stat(_ title: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.8))
            Text(Fmt.money(value, wallet))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.borderless)
    }
}

struct EntryRow: View {
    let entry: Entry

    var body: some View {
        let isFund = entry.type == .fund
        HStack(spacing: 12) {
            Image(systemName: isFund ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                .font(.title2)
                .foregroundStyle(isFund ? Color.green : Color.red)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.category)
                    .font(.body.weight(.medium))
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                        .lineLimit(1)
                }
                Text(Fmt.day.string(from: entry.date))
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)
            }

            Spacer()

            Text((isFund ? "+ " : "- ") + Fmt.money(entry.amount, entry.wallet))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(isFund ? Color.green : Color.red)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}

struct MonthHeader: View {
    let group: MonthGroup
    let wallet: Wallet

    var body: some View {
        let fund = group.items.filter { $0.type == .fund }.reduce(0) { $0 + $1.amount }
        let exp = group.items.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        HStack {
            Text(Fmt.month.string(from: group.month))
            Spacer()
            if fund > 0 {
                Text("+" + Fmt.money(fund, wallet))
                    .foregroundStyle(Color.green)
            }
            if exp > 0 {
                Text("-" + Fmt.money(exp, wallet))
                    .foregroundStyle(Color.red)
            }
        }
        .font(.caption.weight(.semibold))
    }
}

struct CategoryBar: View {
    let name: String
    let value: Double
    let fraction: Double
    let wallet: Wallet

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(name)
                    .font(.subheadline)
                Spacer()
                Text(Fmt.money(value, wallet))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.15))
                    Capsule()
                        .fill(LinearGradient(colors: wallet.gradient, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, geo.size.width * CGFloat(fraction)))
                }
            }
            .frame(height: 8)
        }
        .padding(.vertical, 2)
    }
}
