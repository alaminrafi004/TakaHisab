import SwiftUI

@main
struct TakaHisabApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            WalletView(wallet: .bdt)
                .tabItem { Label(Wallet.bdt.tabTitle, systemImage: "banknote") }

            WalletView(wallet: .myr)
                .tabItem { Label(Wallet.myr.tabTitle, systemImage: "creditcard") }

            SettingsView()
                .tabItem { Label("সেটিংস", systemImage: "gearshape") }
        }
    }
}
