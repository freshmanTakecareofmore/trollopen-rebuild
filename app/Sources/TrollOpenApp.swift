import SwiftUI

@main struct TrollOpenApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene { WindowGroup { HomeView().environmentObject(store) } }
}
