import Foundation
import SwiftUI

struct CategoryTotal: Identifiable {
    let name: String
    let total: Double
    var id: String { name }
}

final class Store: ObservableObject {
    @Published private(set) var entries: [Entry] = []

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("taka_hisab_data.json")
        load()
    }

    private func makeDecoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private func makeEncoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let list = try? makeDecoder().decode([Entry].self, from: data) {
            entries = list
        }
    }

    private func save() {
        guard let data = try? makeEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    func add(_ entry: Entry) {
        entries.append(entry)
        save()
    }

    func update(_ entry: Entry) {
        if let i = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[i] = entry
            save()
        }
    }

    func delete(_ entry: Entry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func deleteAll(in wallet: Wallet) {
        entries.removeAll { $0.wallet == wallet }
        save()
    }

    func entries(for wallet: Wallet) -> [Entry] {
        entries.filter { $0.wallet == wallet }.sorted { $0.date > $1.date }
    }

    func totalFund(_ wallet: Wallet) -> Double {
        entries.filter { $0.wallet == wallet && $0.type == .fund }.reduce(0) { $0 + $1.amount }
    }

    func totalExpense(_ wallet: Wallet) -> Double {
        entries.filter { $0.wallet == wallet && $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    func balance(_ wallet: Wallet) -> Double {
        totalFund(wallet) - totalExpense(wallet)
    }

    func monthExpense(_ wallet: Wallet, date: Date = Date()) -> Double {
        let cal = Calendar.current
        return entries
            .filter { $0.wallet == wallet && $0.type == .expense && cal.isDate($0.date, equalTo: date, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    func monthCategoryBreakdown(_ wallet: Wallet, date: Date = Date()) -> [CategoryTotal] {
        let cal = Calendar.current
        var dict: [String: Double] = [:]
        for e in entries where e.wallet == wallet && e.type == .expense && cal.isDate(e.date, equalTo: date, toGranularity: .month) {
            dict[e.category, default: 0] += e.amount
        }
        return dict.map { CategoryTotal(name: $0.key, total: $0.value) }.sorted { $0.total > $1.total }
    }

    func makeBackupFile() -> URL? {
        guard let data = try? makeEncoder().encode(entries) else { return nil }
        let name = "TakaHisab-backup-\(Self.stamp()).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: [.atomic])
            return url
        } catch {
            return nil
        }
    }

    func makeCSVFile() -> URL? {
        var lines = ["Date,Section,Type,Category,Amount,Note"]
        let sorted = entries.sorted { $0.date < $1.date }
        for e in sorted {
            let cols = [
                Fmt.day.string(from: e.date),
                e.wallet.code,
                e.type == .fund ? "Fund" : "Expense",
                e.category,
                Fmt.plainNumber(e.amount),
                e.note
            ].map(Self.csvEscape)
            lines.append(cols.joined(separator: ","))
        }
        let text = "\u{FEFF}" + lines.joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("TakaHisab-\(Self.stamp()).csv")
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func importBackup(from url: URL) throws -> Int {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let list = try makeDecoder().decode([Entry].self, from: data)
        entries = list
        save()
        return list.count
    }

    private static func stamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: Date())
    }

    private static func csvEscape(_ s: String) -> String {
        if s.contains(",") || s.contains("\"") || s.contains("\n") {
            return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return s
    }
}
