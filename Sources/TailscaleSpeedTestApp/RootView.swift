import SwiftUI

struct RootView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "TailscaleSpeedTest",
                systemImage: "speedometer",
                description: Text("Repository scaffold created. Implement the MVP phases in PLAN.md.")
            )
            .navigationTitle("TailscaleSpeedTest")
        }
    }
}
