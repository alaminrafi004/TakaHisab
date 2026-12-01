import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SettingsView: View {
    @EnvironmentObject var store: Store

    @State private var shareItem: ShareItem?
    @State private var showImporter = false
    @State private var confirmImport = false
    @State private var deleteTarget: Wallet?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                Section("সারসংক্ষেপ") {
                    ForEach(Wallet.allCases) { w in
                        HStack {
                            Text(w.title)
                            Spacer()
                            Text(Fmt.money(store.balance(w), w))
                                .bold()
                                .monospacedDigit()
                        }
                    }
                    HStack {
                        Text("মোট এন্ট্রি")
                        Spacer()
                        Text("\(store.entries.count)")
                            .foregroundStyle(Color.secondary)
                    }
                }

                Section {
                    Button {
                        if let url = store.makeBackupFile() {
                            shareItem = ShareItem(url: url)
                        } else {
                            message = "Backup তৈরি করা যায়নি।"
                        }
                    } label: {
                        Label("Backup নিন (Files / Drive / WhatsApp-এ রাখুন)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        confirmImport = true
                    } label: {
                        Label("Backup থেকে ডাটা ফিরিয়ে আনুন", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        if let url = store.makeCSVFile() {
                            shareItem = ShareItem(url: url)
                        } else {
                            message = "CSV তৈরি করা যায়নি।"
                        }
                    } label: {
                        Label("Excel (CSV) হিসেবে এক্সপোর্ট", systemImage: "tablecells")
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("সব ডাটা শুধু আপনার iPhone-এ সেভ থাকে। মাঝে মাঝে Backup নিয়ে Files বা Google Drive-এ রেখে দিন, যাতে ফোন বদলালে বা অ্যাপ আবার ইন্সটল করলে ডাটা ফেরত আনা যায়।")
                }

                Section("ডাটা মুছুন") {
                    ForEach(Wallet.allCases) { w in
                        Button(role: .destructive) {
                            deleteTarget = w
                        } label: {
                            Label("\(w.title)-এর সব এন্ট্রি মুছুন", systemImage: "trash")
                        }
                    }
                }

                Section {
                    HStack {
                        Text("Taka Hisab")
                        Spacer()
                        Text("v1.0")
                            .foregroundStyle(Color.secondary)
                    }
                }
            }
            .navigationTitle("সেটিংস")
            .sheet(item: $shareItem) { item in
                ActivityView(items: [item.url])
            }
            .alert("Backup থেকে ফিরিয়ে আনবেন?", isPresented: $confirmImport) {
                Button("ফাইল বেছে নিন") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showImporter = true }
                }
                Button("না", role: .cancel) {}
            } message: {
                Text("এখনকার সব ডাটা সরিয়ে Backup ফাইলের ডাটা বসানো হবে।")
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [UTType.json], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    do {
                        let count = try store.importBackup(from: url)
                        message = "\(count) টা এন্ট্রি ফিরিয়ে আনা হয়েছে ✅"
                    } catch {
                        message = "এই ফাইলটা পড়া যায়নি। সঠিক TakaHisab backup (.json) ফাইল বেছে নিন।"
                    }
                case .failure:
                    message = "ফাইল খোলা যায়নি।"
                }
            }
            .alert("সব এন্ট্রি মুছবেন?", isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            )) {
                Button("মুছুন", role: .destructive) {
                    if let w = deleteTarget { store.deleteAll(in: w) }
                    deleteTarget = nil
                }
                Button("না", role: .cancel) { deleteTarget = nil }
            } message: {
                Text("\(deleteTarget?.title ?? "")-এর সব ফান্ড ও খরচ মুছে যাবে। এটা ফেরত আনা যাবে না (Backup থাকলে আনা যাবে)।")
            }
            .alert(message ?? "", isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )) {
                Button("ঠিক আছে", role: .cancel) { message = nil }
            }
        }
    }
}
