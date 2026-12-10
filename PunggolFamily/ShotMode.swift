import SwiftUI

/// Debug-only: `-shot <name>` launches straight into one screen so screenshots/video can be scripted.
enum ShotMode {
    static var current: String? {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-shot"), i + 1 < a.count { return a[i + 1] }
        #endif
        return nil
    }

    static func apply(_ app: AppState) {
        guard let s = current else { return }
        app.onboarded = !["welcome", "prefs"].contains(s)
        app.tab = ["discover": 0, "map": 1, "saved": 2, "community": 3][s] ?? 0
        app.organiser = s == "org"
    }

    @ViewBuilder static func screen(_ s: String, _ app: AppState) -> some View {
        let kite = app.event("kite")!
        switch s {
        case "poll": NavigationStack { OrgPoll() }
        case "prefs": NavigationStack { PreferencesView(onboarding: true) }
        case "filters": FiltersView()
        case "detail": NavigationStack { EventDetail(id: "kite") }
        case "alerts": NavigationStack { AlertsView() }
        case "create": NavigationStack { CreateEvent(existing: nil) }
        case "cancel": NavigationStack { CancelEvent(e: kite) }
        case "register": NavigationStack { RegisterConfirm(e: kite) }
        case "report": NavigationStack { ReportInfo(e: kite) }
        default: EmptyView()
        }
    }
}

