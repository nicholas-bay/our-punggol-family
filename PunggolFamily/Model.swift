import SwiftUI
import CoreLocation
import Observation

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let brand = Color(hex: 0x0F766E)
    static let brandSoft = Color(hex: 0xE6F2F0)
    static let amber = Color(hex: 0xB45309)
    static let amberSoft = Color(hex: 0xFEF3E2)
    static let page = Color(hex: 0xF7F7F5)
    static let line = Color(hex: 0xE5E7EB)
    static let fill = Color(hex: 0xF3F4F6)
    static let sub = Color(hex: 0x4B5563)
}

struct Event: Identifiable {
    let id: String
    var title: String
    var date: String        // "Sat 14 Nov"
    var time: String        // "4:00–6:00pm"
    var place: String
    var organiser: String
    var area: String
    var distance: Int       // metres from home
    var ages: ClosedRange<Int>
    var cost: Int
    var stroller = true
    var nursing = false
    var type: String
    var weekend = false
    var tint: Color
    var lat: Double
    var lon: Double
    var registerBy: String? = nil
    var updated = "2 days ago"
    var going = 0
    var note: String? = nil
    var pin: String

    var coord: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }
    var costLabel: String { cost == 0 ? "Free" : "$\(cost)" }
    var agesLabel: String { "Ages \(ages.lowerBound)–\(ages.upperBound)" }
    var distLabel: String { distance < 1000 ? "\(distance) m" : String(format: "%.1f km", Double(distance) / 1000) }

    static let samples: [Event] = [
        Event(id: "kite", title: "Family Kite Flying Afternoon", date: "Sat 14 Nov", time: "4:00–6:00pm", place: "Punggol Waterway Park", organiser: "Punggol Waterway East Residents' Network", area: "Near me", distance: 450, ages: 3...8, cost: 0, type: "Outdoor", weekend: true, tint: Color(hex: 0xD7EAE7), lat: 1.4093, lon: 103.9066, registerBy: "Thu 12 Nov", going: 12, pin: "Kite Day"),
        Event(id: "music", title: "Toddler Music & Movement", date: "Sun 15 Nov", time: "10:00–11:00am", place: "Punggol 21 CC", organiser: "Punggol 21 Community Club", area: "Matilda", distance: 1200, ages: 1...4, cost: 5, nursing: true, type: "Music", weekend: true, tint: Color(hex: 0xE8E1F2), lat: 1.4029, lon: 103.9122, registerBy: "12 Nov", going: 8, pin: "Music · 1.2km"),
        Event(id: "story", title: "Void Deck Storytime", date: "Fri 13 Nov", time: "7:30–8:15pm", place: "Blk [XXX] void deck", organiser: "Waterway East RN", area: "Near me", distance: 150, ages: 3...7, cost: 0, type: "Arts & craft", tint: Color(hex: 0xF3E3D3), lat: 1.4071, lon: 103.9031, going: 5, pin: "Storytime"),
        Event(id: "trail", title: "Coastal Nature Trail", date: "Sat 28 Nov", time: "8:30–10:30am", place: "Punggol Point Park", organiser: "Punggol Coast RN", area: "Punggol Coast", distance: 2400, ages: 5...10, cost: 0, type: "Outdoor", weekend: true, tint: Color(hex: 0xDDEBD3), lat: 1.4153, lon: 103.9137, going: 9, note: "Moved from Sat 21 Nov", pin: "Trail"),
        Event(id: "craft", title: "Little Makers Craft Morning", date: "Sun 15 Nov", time: "9:30–11:00am", place: "Northshore Plaza", organiser: "Northshore RN", area: "Northshore", distance: 900, ages: 4...9, cost: 8, type: "Arts & craft", weekend: true, tint: Color(hex: 0xFBE3E0), lat: 1.4122, lon: 103.9005, registerBy: "13 Nov", going: 6, pin: "Craft"),
    ]
}

struct Filters {
    var area: String? = nil
    var within1km = false
    var weekendOnly = false
    var ages: Set<String> = []
    var types: Set<String> = []
    var freeOnly = false
    var stroller = false
    var nursing = false

    var count: Int { (area != nil ? 1 : 0) + (within1km ? 1 : 0) + (weekendOnly ? 1 : 0) + ages.count + types.count + [freeOnly, stroller, nursing].filter { $0 }.count }

    static let ageBuckets: [String: ClosedRange<Int>] = ["0–1": 0...1, "2–3": 2...3, "4–6": 4...6, "7–9": 7...9, "10–12": 10...12]

    func matches(_ e: Event) -> Bool {
        if let area, area != "Near me", e.area != area { return false }
        if area == "Near me", e.distance > 500 { return false }
        if within1km, e.distance > 1000 { return false }
        if weekendOnly, !e.weekend { return false }
        if !ages.isEmpty, !ages.contains(where: { Filters.ageBuckets[$0]!.overlaps(e.ages) }) { return false }
        if !types.isEmpty, !types.contains(e.type) { return false }
        if freeOnly, e.cost > 0 { return false }
        if stroller, !e.stroller { return false }
        if nursing, !e.nursing { return false }
        return true
    }
}

struct AlertItem: Identifiable {
    let id = UUID()
    var title: String, body: String, when: String
    var isNew: Bool
    var icon: String
}

struct PollOption: Identifiable {
    let id = UUID()
    var name: String
    var votes: Int
}

@Observable final class AppState {
    var onboarded = UserDefaults.standard.bool(forKey: "onboarded") { didSet { UserDefaults.standard.set(onboarded, forKey: "onboarded") } }
    var organiser = false
    var tab = 0
    var events = Event.samples
    var saved: Set<String> = ["kite", "music", "trail"]
    var going: Set<String> = ["kite"]
    var registered: Set<String> = ["music"]
    var smallGroup: Set<String> = ["kite"]
    var cancelled: Set<String> = []
    var remindDayBefore = true
    var remindBeforeClose = true
    var filters = Filters()
    var search = ""
    var radius = 1000.0

    // family profile
    var childAges: Set<String> = ["2–3", "4–6"]
    var interests: Set<String> = ["Outdoor & nature"]
    var homeArea = "Waterway East"
    var freeTimes: Set<String> = ["Sat / Sun AM", "Sat / Sun PM"]

    var poll = [PollOption(name: "Parent-child cooking class", votes: 18), PollOption(name: "Neighbourhood scavenger trail", votes: 31), PollOption(name: "Christmas craft morning", votes: 24), PollOption(name: "Family sports day", votes: 12)]
    var myVote: UUID?
    var alerts = [
        AlertItem(title: "Date changed: Coastal Nature Trail", body: "Moved from Sat 21 Nov to Sat 28 Nov due to park works. Your save is kept.", when: "1 hr ago", isNew: true, icon: "calendar.badge.exclamationmark"),
        AlertItem(title: "New match: Family Kite Flying Afternoon", body: "Ages 3–8 · Free · 450 m away · this Saturday afternoon", when: "3 hrs ago", isNew: true, icon: "sparkles"),
        AlertItem(title: "Registration closes in 2 days", body: "Toddler Music & Movement · 6 slots left", when: "Yesterday", isNew: false, icon: "clock"),
        AlertItem(title: "Your RN wants your input", body: "Vote: what family activity should we run in December?", when: "2 days ago", isNew: false, icon: "checkmark.square"),
        AlertItem(title: "Tomorrow: Void Deck Storytime", body: "Fri 7:30pm at Blk [XXX]. Bring a mat.", when: "3 days ago", isNew: false, icon: "bell"),
    ]

    var visible: [Event] { events.filter { !cancelled.contains($0.id) } }
    var results: [Event] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        return visible.filter { filters.matches($0) && (q.isEmpty || [$0.title, $0.place, $0.organiser].contains { $0.lowercased().contains(q) }) }
    }
    var unread: Int { alerts.filter(\.isNew).count }
    func event(_ id: String) -> Event? { events.first { $0.id == id } }
    func toggle(_ set: inout Set<String>, _ v: String) { if set.contains(v) { set.remove(v) } else { set.insert(v) } }
}
