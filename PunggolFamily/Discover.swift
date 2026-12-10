import SwiftUI
import MapKit

struct DiscoverView: View {
    @Environment(AppState.self) var app
    @State private var showFilters = false
    @State private var showAlerts = false
    @State private var showPrefs = false
    var body: some View {
        @Bindable var app = app
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header
                SectionLabel("Recommended for your family").padding(.top, 4)
                if app.results.isEmpty {
                    ContentUnavailableView("No events match", systemImage: "magnifyingglass", description: Text("Try clearing a filter."))
                }
                ForEach(app.results) { EventCard(e: $0) }
            }.padding(16)
        }
        .background(Color.page)
        .navigationTitle("Discover Punggol").navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .eventDestination()
        .sheet(isPresented: $showFilters) { FiltersView() }
        .sheet(isPresented: $showAlerts) { NavigationStack { AlertsView() }.environment(app) }
        .sheet(isPresented: $showPrefs) { NavigationStack { PreferencesView() }.environment(app) }
    }

    var header: some View {
        @Bindable var app = app
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hi, Tan family").font(.footnote).foregroundStyle(Color.sub)
                    Text("Discover Punggol").font(.title.weight(.heavy))
                }
                Spacer()
                Button { showAlerts = true } label: {
                    Image(systemName: "bell").font(.title3).frame(width: 44, height: 44).background(Color.fill, in: Circle())
                        .overlay(alignment: .topTrailing) {
                            if app.unread > 0 { Text("\(app.unread)").font(.caption2.bold()).foregroundStyle(.white).frame(minWidth: 16, minHeight: 16).background(Color.amber, in: Capsule()) }
                        }
                }.buttonStyle(.plain).accessibilityLabel("Alerts, \(app.unread) new")
            }
            HStack(spacing: 10) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.sub)
                    TextField("Search events, places, organisers", text: $app.search).font(.subheadline)
                }.padding(.horizontal, 12).frame(height: 44).background(Color.fill, in: RoundedRectangle(cornerRadius: 12))
                Button { showFilters = true } label: {
                    Image(systemName: "slider.horizontal.3").foregroundStyle(.white).frame(width: 44, height: 44)
                        .background(Color.brand, in: RoundedRectangle(cornerRadius: 12))
                }.accessibilityLabel("Filters")
            }
            HStack(alignment: .top) {
                Flow(spacing: 6) {
                    ForEach(summary, id: \.self) { Text($0).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 6).background(Color.brandSoft, in: Capsule()).foregroundStyle(Color.brand) }
                }
                Spacer()
                Button("Edit") { showPrefs = true }.font(.footnote.weight(.semibold))
            }
            Picker("View", selection: Binding(get: { 0 }, set: { if $0 == 1 { app.tab = 1 } })) {
                Text("List").tag(0); Text("Map").tag(1)
            }.pickerStyle(.segmented)
        }
    }

    var summary: [String] {
        var s: [String] = []
        if !app.childAges.isEmpty { s.append("Ages " + app.childAges.sorted().joined(separator: ", ")) }
        s.append(app.homeArea)
        if app.freeTimes.contains(where: { $0.hasPrefix("Sat") }) { s.append("Weekends") }
        return s
    }
}

struct FiltersView: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    @State private var saveDefault = false
    var body: some View {
        @Bindable var app = app
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SectionLabel("Area")
                    Flow { ForEach(["Near me", "Punggol Coast", "Matilda", "Northshore"], id: \.self) { a in
                        Chip(text: a, on: app.filters.area == a) { app.filters.area = app.filters.area == a ? nil : a } } }
                    SectionLabel("Distance from home")
                    Chip(text: "Within 1 km", on: app.filters.within1km) { app.filters.within1km.toggle() }
                    SectionLabel("Date & time")
                    Chip(text: "This weekend", on: app.filters.weekendOnly) { app.filters.weekendOnly.toggle() }
                    SectionLabel("Child's age")
                    ChipGroup(options: ["0–1", "2–3", "4–6", "7–9", "10–12"], selection: $app.filters.ages)
                    SectionLabel("Activity type")
                    ChipGroup(options: ["Outdoor", "Arts & craft", "Sports", "Music", "Workshop"], selection: $app.filters.types)
                    SectionLabel("Cost & access")
                    Toggle("Free events only", isOn: $app.filters.freeOnly)
                    Toggle("Stroller-friendly", isOn: $app.filters.stroller)
                    Toggle("Nursing room nearby", isOn: $app.filters.nursing)
                    Toggle("Save as my default filter", isOn: $saveDefault)
                }.padding(20)
            }
            .background(Color.page)
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: "Show \(app.results.count) event\(app.results.count == 1 ? "" : "s")") { dismiss() }.padding().background(.bar)
            }
            .navigationTitle("Filters").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Reset") { app.filters = Filters() } } }
        }
        .presentationDetents([.large])
    }
}

struct MapScreen: View {
    @Environment(AppState.self) var app
    @State private var selected: String?
    @State private var showFilters = false
    static let home = CLLocationCoordinate2D(latitude: 1.4075, longitude: 103.9040)
    var body: some View {
        @Bindable var app = app
        Map(initialPosition: .region(MKCoordinateRegion(center: Self.home, latitudinalMeters: 5000, longitudinalMeters: 5000))) {
            Annotation("Home", coordinate: Self.home) { Image(systemName: "house.circle.fill").font(.title).foregroundStyle(Color.brand) }
            MapCircle(center: Self.home, radius: app.radius).foregroundStyle(Color.brand.opacity(0.12)).stroke(Color.brand, lineWidth: 1.5)
            ForEach(app.results) { e in
                Annotation(e.pin, coordinate: e.coord) {
                    Button { selected = e.id } label: {
                        Text(e.pin).font(.caption.weight(.bold)).padding(.horizontal, 10).padding(.vertical, 6)
                            .background(selected == e.id ? Color.brand : .white, in: Capsule())
                            .foregroundStyle(selected == e.id ? .white : .primary).shadow(radius: 2)
                    }
                }
            }
        }
        .mapControls { MapCompass() }
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                HStack {
                    Text("Events near you").font(.headline)
                    Spacer()
                    Button("Filters (\(app.filters.count))") { showFilters = true }.font(.subheadline.weight(.semibold))
                }
                Picker("Radius", selection: $app.radius) {
                    ForEach([500.0, 1000, 2000, 3000], id: \.self) { Text($0 < 1000 ? "\(Int($0)) m" : "\(Int($0 / 1000)) km").tag($0) }
                }.pickerStyle(.segmented)
            }.padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).padding(12)
        }
        .overlay(alignment: .bottom) {
            if let id = selected, let e = app.event(id) {
                EventCard(e: e).shadow(radius: 4).padding(12)
            }
        }
        .navigationTitle("Map").navigationBarTitleDisplayMode(.inline).toolbar(.hidden, for: .navigationBar)
        .eventDestination()
        .sheet(isPresented: $showFilters) { FiltersView() }
    }
}
