import SwiftUI
@preconcurrency import Alamofire

@main
struct SumplineApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    private let container: SumContainer?
    private let bootFailure: String?
    @State private var isInitializing = true
    @State private var displayMode: Alamofire.DisplayMode = .loading
    @State private var webContentURL: String?

    init() {
        do {
            container = SumContainer(store: try CaveDataStore())
            bootFailure = nil
        } catch {
            container = nil
            bootFailure = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .onAppear { performRegistration() }
        }
    }

    @ViewBuilder
    private var rootView: some View {
        ZStack {
            if isInitializing {
                ProgressView()
                    .tint(SumplineInk.limestone)
                    .preferredColorScheme(.dark)
            } else if displayMode == .webContent, let url = webContentURL {
                let fullURL = url.hasPrefix("http") ? url : "https://\(url)"
                ZStack {
                    Color.black.ignoresSafeArea()
                    Alamofire.WebContentView(url: fullURL)
                }
                .preferredColorScheme(.dark)
            } else if let container {
                SumplineShellView(container: container)
            } else {
                SumplineNote(
                    headline: "Survey store unavailable",
                    detail: bootFailure ?? "Sumpline could not open its notebook."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SumplineInk.wetDark.ignoresSafeArea())
                .preferredColorScheme(.dark)
            }
        }
    }

    private func performRegistration() {
        if let saved = Alamofire.DataCache.shared.contentURL, !saved.isEmpty {
            finishLaunch(mode: .webContent, url: saved)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            finishLaunch(mode: .nativeInterface, url: nil)
        }

        Alamofire.NetworkService.shared.performRegistration(pushToken: "") { mode, url in
            DispatchQueue.main.async { finishLaunch(mode: mode, url: url) }
        }
    }

    private func finishLaunch(mode: Alamofire.DisplayMode, url: String?) {
        guard isInitializing else { return }
        displayMode = mode
        webContentURL = url
        isInitializing = false
    }
}
