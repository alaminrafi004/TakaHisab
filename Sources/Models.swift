import Foundation
import SwiftUI

// MARK: - Wallet (দুইটা আলাদা সেকশন)

enum Wallet: String, Codable, CaseIterable, Identifiable {
    case bdt
    case myr

    var id: String { rawValue }

    var symbol: String { self == .bdt ? "৳" : "RM" }
    var code: String { self == .bdt ? "BDT" : "MYR" }
    var title: String { self == .bdt ? "বাংলা টাকা" : "মালয়েশিয়ান রিংগিত" }
    var tabTitle: String { self == .bdt ? "৳ টাকা" : "RM রিংগিত" }

    var gradient: [Color] {
        switch self {
        case .bdt:
            return [Color(red: 0.00, green: 0.42, blue: 0.31), Color(red: 0.02, green: 0.60, blue: 0.42)]
        case .myr:
            return [Color(red: 0.05, green: 0.10, blue: 0.45), Color(red: 0.12, green: 0.32, blue: 0.75)]
        }
    }
}

// MARK: - Entry type

enum EntryType: String, Codable, CaseIterable, Identifiable {
    case fund
    case expense

    var id: String { rawValue }
    var title: String { self == .fund ? "ফান্ড / আয়" : "খরচ" }
}

// MARK: - Entry

struct Entry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var wallet: Wallet
    var type: EntryType
    var amount: Double
    var category: String
    var note: String
    var date: Date
}

// MARK: - Categories

enum Categories {
    static let fund: [String] = [
        "শুরুর ফান্ড",
        "বেতন",
        "ফ্রিল্যান্স / কাজের টাকা",
        "কেউ পাঠিয়েছে",
        "ধার পেয়েছি",
        "অন্যান্য আয়"
    ]

    static let expense: [String] = [
        "খাবার",
        "বাজার / গ্রোসারি",
        "যাতায়াত",
        "বাসা ভাড়া",
        "বিল (বিদ্যুৎ/পানি)",
        "মোবাইল / ইন্টারনেট",
        "পড়াশোনা",
        "পরিবারে পাঠানো",
        "শপিং",
        "চিকিৎসা",
        "ধার দিয়েছি / শোধ",
        "অন্যান্য খরচ"
    ]

    static func list(for type: EntryType) -> [String] {
        type == .fund ? fund : expense
    }
}

// MARK: - Formatting helpers

enum Fmt {
    private static let number: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    private static let plain: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .none
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        f.usesGroupingSeparator = false
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    static let month: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    static let day: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    static func money(_ value: Double, _ wallet: Wallet) -> String {
        let s = number.string(from: NSNumber(value: value)) ?? String(value)
        return "\(wallet.symbol) \(s)"
    }

    static func plainNumber(_ value: Double) -> String {
        plain.string(from: NSNumber(value: value)) ?? String(value)
    }
}
