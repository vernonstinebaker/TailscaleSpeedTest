import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    @Binding var isPresented: Bool

    func makeUIViewController(context _: Context) -> UIViewController {
        let container = UIViewController()
        container.view.backgroundColor = .clear
        return container
    }

    func updateUIViewController(_ container: UIViewController, context _: Context) {
        guard container.presentedViewController == nil else { return }

        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)

        if let popover = activity.popoverPresentationController {
            popover.sourceView = container.view
            popover.sourceRect = container.view.bounds
            popover.permittedArrowDirections = []
        }

        activity.completionWithItemsHandler = { _, _, _, _ in
            Task { @MainActor in
                isPresented = false
            }
        }

        container.present(activity, animated: true)
    }
}
