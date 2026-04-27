import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ContactsViewModel()

    var body: some View {
        TabView {
            ContactListView()
                .tabItem { Label("Contacts", systemImage: "person.3") }

            InsightsDashboardView()
                .tabItem { Label("Insights", systemImage: "chart.bar.xaxis") }
        }
        .environmentObject(viewModel)
        .onAppear { viewModel.checkAuthorization() }
    }
}
