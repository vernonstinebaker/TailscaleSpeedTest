import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let onComplete: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onComplete: onComplete)
    }

    func makeUIViewController(context _: Context) -> UIViewController {
        let container = UIViewController()
        container.view.backgroundColor = .clear
        return container
    }

    func updateUIViewController(_ container: UIViewController, context: Context) {
        guard !context.coordinator.didPresent else { return }
        context.coordinator.didPresent = true

        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)

        if let popover = activity.popoverPresentationController {
            popover.sourceView = container.view
            popover.sourceRect = container.view.bounds
            popover.permittedArrowDirections = []
        }

        activity.completionWithItemsHandler = { [weak container] _, _, _, _ in
            context.coordinator.onComplete()
            // Break the retain cycle by explicitly dismissing from the container
            if let container, container.presentedViewController != nil {
                container.dismiss(animated: false)
            }
        }

        container.present(activity, animated: true)
    }

    class Coordinator {
        var didPresent = false
        let onComplete: () -> Void

        init(onComplete: @escaping () -> Void) {
            self.onComplete = onComplete
        }
    }
}
