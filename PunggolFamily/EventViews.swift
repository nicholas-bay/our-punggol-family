import SwiftUI

struct EventDetail: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    let id: String
    @State private var showRegister = false
    @State private var showReport = false
    var body: some View {
        if let e = app.event(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RoundedRectangle(cornerRadius: 0).fill(e.tint).frame(height: 180)
                        .overlay(Label("Event photo", systemImage: "photo").foregroundStyle(Color.sub))
                    VStack(alignment: .leading, spacing: 16) {
                        Text(e.title).font(.title2.weight(.heavy))
                        HStack {
                            Text("by \(e.organiser)").font(.footnote).foregroundStyle(Color.sub)
                            Label("Verified", systemImage: "checkmark.seal.fill").font(.caption.bold()).foregroundStyle(Color.brand)
                        }
                        if let n = e.note { Label(n, systemImage: "exclamationmark.triangle.fill").font(.footnote.bold()).foregroundStyle(Color.amber) }
                        info("calendar", "\(e.date), \(e.time)", "Drop in anytime")
                        HStack(alignment: .top) {
                            info("mappin.and.ellipse", e.place, "\(e.distLabel) from home")
                            Spacer()
                            Button("View on map") { app.tab = 1; dismiss() }.font(.footnote.weight(.semibold))
                        }
                        info("figure.and.child.holdinghands", e.agesLabel, "A parent must stay")
                        info("tag", e.costLabel, e.registerBy.map { "Register by \($0)" } ?? "No registration needed")
                        SectionLabel("Good to know")
                        Flow {
                            if e.stroller { Tag(text: "Stroller access") }
                            Tag(text: "Toilets 100 m")
                            if e.nursing { Tag(text: "Nursing room at CC") }
                            Tag(text: "Rain: moves to void deck")
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(e.going + (app.going.contains(id) && e.going == 0 ? 1 : 0)) families near you are going").font(.subheadline.weight(.bold))
                            Toggle("Join a small group of families to go together", isOn: Binding(get: { app.smallGroup.contains(id) }, set: { _ in app.toggle(&app.smallGroup, id) })).font(.footnote)
                        }.card()
                        HStack {
                            Text("Updated by organiser \(e.updated)").font(.caption).foregroundStyle(Color.sub)
                            Spacer()
                            Button("Report outdated info") { showReport = true }.font(.caption.weight(.semibold))
                        }
                    }.padding(.horizontal, 20)
                }
            }
            .background(Color.page).ignoresSafeArea(edges: .top)
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button { app.toggle(&app.saved, id) } label: { Image(systemName: app.saved.contains(id) ? "bookmark.fill" : "bookmark") }
                    .accessibilityLabel(app.saved.contains(id) ? "Unsave" : "Save")
            } }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 10) {
                    PrimaryButton(title: app.going.contains(id) ? "✓ I'm going" : "I'm going", filled: false) { app.toggle(&app.going, id) }
                    PrimaryButton(title: app.registered.contains(id) ? "Registered" : "Register") {
                        app.registered.insert(id); app.saved.insert(id); showRegister = true
                    }
                }.padding().background(.bar)
            }
            .sheet(isPresented: $showRegister) { NavigationStack { RegisterConfirm(e: e) } }
            .sheet(isPresented: $showReport) { NavigationStack { ReportInfo(e: e) } }
        }
    }
    func info(_ icon: String, _ t: String, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(Color.brand).frame(width: 36, height: 36).background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) { Text(t).font(.subheadline.weight(.bold)); Text(s).font(.caption).foregroundStyle(Color.sub) }
        }
    }
}

struct RegisterConfirm: View {
    @Environment(\.dismiss) var dismiss
    let e: Event
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 48)).foregroundStyle(Color.brand)
                Text("You're registered!").font(.title.weight(.heavy))
                Text("Registered through the organiser's official page. Booking ref [XXXX].").foregroundStyle(Color.sub)
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.title).font(.headline)
                    Text("\(e.date) · \(e.time)").font(.subheadline).foregroundStyle(Color.sub)
                    Text("\(e.place) · \(e.distLabel)").font(.subheadline).foregroundStyle(Color.sub)
                }.card()
                SectionLabel("REMINDERS SET")
                Label("The night before, 8:00pm", systemImage: "bell")
                Label("2 hours before", systemImage: "bell")
                Text("You'll also get an alert if the organiser changes or cancels the event.").font(.caption).foregroundStyle(Color.sub)
                Text("\(e.going) nearby families are going. Join a small group on the event page to go together.").font(.footnote.weight(.semibold)).foregroundStyle(Color.amber)
                PrimaryButton(title: "Add to calendar", filled: false) { }
                PrimaryButton(title: "Done") { dismiss() }
            }.padding(20)
        }.background(Color.page).navigationTitle("Registration").navigationBarTitleDisplayMode(.inline)
    }
}

struct ReportInfo: View {
    @Environment(\.dismiss) var dismiss
    let e: Event
    @State private var reason: String? = nil
    @State private var details = ""
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.title).font(.headline)
                    Text("by \(e.organiser) · updated \(e.updated)").font(.caption).foregroundStyle(Color.sub)
                }
                SectionLabel("What looks wrong?")
                ForEach(["Date or time has changed", "Location has changed", "Event seems cancelled or full", "Cost or registration details are wrong", "Something else"], id: \.self) { r in
                    Button { reason = r } label: {
                        HStack { Image(systemName: reason == r ? "largecircle.fill.circle" : "circle").foregroundStyle(Color.brand); Text(r).foregroundStyle(.primary); Spacer() }.card()
                    }.buttonStyle(.plain)
                }
                SectionLabel("Details (optional)")
                TextField("Tell the organiser more", text: $details, axis: .vertical).lineLimit(3...5).padding(12).background(.white, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.line))
                Text("Sent to the organiser. If several families report the same issue, the listing is marked “may be outdated” until the organiser confirms.").font(.caption).foregroundStyle(Color.sub)
                PrimaryButton(title: "Send report") { dismiss() }.disabled(reason == nil).opacity(reason == nil ? 0.5 : 1)
            }.padding(20)
        }.background(Color.page).navigationTitle("Report outdated info").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
    }
}

struct SavedView: View {
    @Environment(AppState.self) var app
    @State private var past = false
    var body: some View {
        @Bindable var app = app
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Show", selection: $past) { Text("Upcoming (\(savedEvents.count))").tag(false); Text("Past").tag(true) }.pickerStyle(.segmented)
                if past {
                    ContentUnavailableView("No past events yet", systemImage: "clock.arrow.circlepath")
                } else {
                    ForEach(savedEvents) { e in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(e.date.uppercased()) · \(e.time.components(separatedBy: "–")[0])").font(.caption.weight(.bold)).foregroundStyle(Color.amber)
                            EventCard(e: e)
                            Text(status(e)).font(.footnote.weight(.semibold)).foregroundStyle(Color.brand)
                        }
                    }
                    SectionLabel("Reminders").padding(.top, 8)
                    Toggle("Day before the event", isOn: $app.remindDayBefore)
                    Toggle("Before registration closes", isOn: $app.remindBeforeClose)
                }
            }.padding(16)
        }
        .background(Color.page).navigationTitle("Saved").eventDestination()
    }
    var savedEvents: [Event] { app.visible.filter { app.saved.contains($0.id) } }
    func status(_ e: Event) -> String {
        if app.registered.contains(e.id) { return "Registered" }
        if let n = e.note { return "\(n) · see update" }
        if let r = e.registerBy { return "Registration closes \(r) · tap to register" }
        return "Saved. We'll remind you the day before."
    }
}

struct AlertsView: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    var body: some View {
        List {
            Section("New") { ForEach(app.alerts.filter(\.isNew)) { row($0) } }
            Section("Earlier") { ForEach(app.alerts.filter { !$0.isNew }) { row($0) } }
        }
        .navigationTitle("Alerts").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { for i in app.alerts.indices { app.alerts[i].isNew = false }; dismiss() } } }
    }
    func row(_ a: AlertItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: a.icon).foregroundStyle(Color.brand).frame(width: 36, height: 36).background(Color.brandSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(a.title).font(.subheadline.weight(.bold))
                Text(a.body).font(.footnote).foregroundStyle(Color.sub)
                Text(a.when).font(.caption).foregroundStyle(Color.sub)
            }
        }.padding(.vertical, 4)
    }
}
