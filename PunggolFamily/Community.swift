import SwiftUI

struct CommunityView: View {
    @Environment(AppState.self) var app
    @State private var suggestion = ""
    @State private var sent = false
    @State private var choice: UUID?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Help decide what happens in your neighbourhood.").foregroundStyle(Color.sub)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("POLL · Waterway East RN").font(.caption.bold()).foregroundStyle(Color.brand)
                        Spacer()
                        Text("Closes in 5 days").font(.caption).foregroundStyle(Color.sub)
                    }
                    Text("Which family activity should we run in December?").font(.headline)
                    let total = max(app.poll.reduce(0) { $0 + $1.votes }, 1)
                    ForEach(app.poll) { o in
                        Button { if app.myVote == nil { choice = o.id } } label: {
                            HStack {
                                Image(systemName: (app.myVote ?? choice) == o.id ? "largecircle.fill.circle" : "circle").foregroundStyle(Color.brand)
                                Text(o.name).foregroundStyle(.primary)
                                Spacer()
                                if app.myVote != nil { Text("\(o.votes * 100 / total)%").font(.footnote.bold()).foregroundStyle(Color.sub) }
                            }.card()
                        }.buttonStyle(.plain)
                    }
                    if app.myVote == nil {
                        PrimaryButton(title: "Vote") {
                            guard let c = choice, let i = app.poll.firstIndex(where: { $0.id == c }) else { return }
                            app.poll[i].votes += 1; app.myVote = c
                        }.disabled(choice == nil).opacity(choice == nil ? 0.5 : 1)
                    } else { Text("Thanks, your vote is in.").font(.footnote.weight(.semibold)).foregroundStyle(Color.brand) }
                }.card()
                SectionLabel("Suggest an activity")
                TextField("What would your family enjoy?", text: $suggestion, axis: .vertical).lineLimit(2...4)
                    .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.line))
                Text(sent ? "Sent to your Residents' Network. Thank you!" : "Sent to your Residents' Network").font(.caption).foregroundStyle(Color.sub)
                PrimaryButton(title: "Send", filled: false) { sent = true; suggestion = "" }
                    .disabled(suggestion.trimmingCharacters(in: .whitespaces).isEmpty).opacity(suggestion.isEmpty ? 0.5 : 1)
                Button("Organiser? Switch to organiser mode") { app.organiser = true }.font(.footnote.weight(.semibold)).frame(maxWidth: .infinity)
            }.padding(16)
        }.background(Color.page).navigationTitle("Community")
    }
}

// MARK: Organiser

struct OrgDashboard: View {
    @Environment(AppState.self) var app
    @State private var cancelling: Event?
    @State private var editing: Event?
    @State private var showNew = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Waterway East RN").font(.title2.weight(.heavy))
                    Label("Verified", systemImage: "checkmark.seal.fill").font(.caption.bold()).foregroundStyle(Color.brand)
                }
                HStack(spacing: 10) {
                    stat("\(app.visible.count)", "Live events"); stat("\(app.saved.count)", "Saves"); stat("\(app.going.count + app.registered.count)", "Going")
                }
                HStack(spacing: 10) {
                    PrimaryButton(title: "New event") { showNew = true }
                    NavigationLink { OrgPoll() } label: {
                        Text("New poll").font(.body.weight(.bold)).frame(maxWidth: .infinity, minHeight: 50)
                            .background(.white, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.line)).foregroundStyle(Color.brand)
                    }
                }
                SectionLabel("Your events")
                ForEach(app.visible) { e in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(e.title).font(.subheadline.weight(.bold))
                        Text(e.note.map { "\($0) · saved families notified" } ?? "\(e.date) · \(e.time.components(separatedBy: "–")[0]) · \(e.place)").font(.caption).foregroundStyle(Color.sub)
                        HStack {
                            Button("Edit") { editing = e }
                            Spacer()
                            Button("Cancel event", role: .destructive) { cancelling = e }
                        }.font(.footnote.weight(.semibold))
                    }.frame(maxWidth: .infinity, alignment: .leading).card()
                }
                NavigationLink { OrgPoll() } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("POLL RUNNING").font(.caption.bold()).foregroundStyle(Color.amber)
                        HStack { Text("December family activity").font(.subheadline.bold()); Spacer(); Text("Results ›").font(.footnote.bold()).foregroundStyle(Color.brand) }
                    }.foregroundStyle(.primary).card()
                }
            }.padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.page)
        .navigationTitle("Organiser mode").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Exit") { app.organiser = false } } }
        .sheet(isPresented: $showNew) { NavigationStack { CreateEvent(existing: nil) } }
        .sheet(item: $editing) { e in NavigationStack { CreateEvent(existing: e) } }
        .sheet(item: $cancelling) { e in NavigationStack { CancelEvent(e: e) } }
    }
    func stat(_ n: String, _ l: String) -> some View {
        VStack { Text(n).font(.title2.weight(.heavy)); Text(l).font(.caption).foregroundStyle(Color.sub) }.frame(maxWidth: .infinity).card()
    }
}

struct CreateEvent: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    let existing: Event?
    @State private var name = ""
    @State private var date = Date()
    @State private var time = Date()
    @State private var place = ""
    @State private var minAge = 3
    @State private var maxAge = 8
    @State private var cost = 0
    @State private var link = ""
    @State private var stroller = true
    @State private var toilets = true
    @State private var nursing = false
    @State private var sheltered = false
    var body: some View {
        Form {
            Section("Event") {
                TextField("Event name", text: $name)
                DatePicker("Date", selection: $date, displayedComponents: .date)
                DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                TextField("Location", text: $place)
            }
            Section("Who and how much") {
                Stepper("Min age: \(minAge)", value: $minAge, in: 0...12)
                Stepper("Max age: \(maxAge)", value: $maxAge, in: 0...12)
                Stepper("Cost: \(cost == 0 ? "Free" : "$\(cost)")", value: $cost, in: 0...100)
                TextField("Registration link (optional)", text: $link).textInputAutocapitalization(.never).keyboardType(.URL)
            }
            Section("Practical info for parents") {
                Toggle("Stroller access", isOn: $stroller); Toggle("Toilets nearby", isOn: $toilets)
                Toggle("Nursing room", isOn: $nursing); Toggle("Sheltered", isOn: $sheltered)
            }
            Section { Text("Edits and cancellations notify every family who saved this event.").font(.footnote).foregroundStyle(Color.sub) }
            Section { Button(existing == nil ? "Publish to Punggol families" : "Save changes", action: publish).bold().disabled(name.isEmpty || place.isEmpty || minAge > maxAge) }
        }
        .navigationTitle(existing == nil ? "New event" : "Edit event").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
        .onAppear {
            guard let e = existing else { return }
            name = e.title; place = e.place; minAge = e.ages.lowerBound; maxAge = e.ages.upperBound; cost = e.cost; stroller = e.stroller; nursing = e.nursing
        }
    }
    func publish() {
        let d = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let t = time.formatted(.dateTime.hour().minute())
        if let e = existing, let i = app.events.firstIndex(where: { $0.id == e.id }) {
            app.events[i].title = name; app.events[i].place = place; app.events[i].ages = minAge...maxAge; app.events[i].cost = cost
            app.events[i].stroller = stroller; app.events[i].nursing = nursing; app.events[i].date = d; app.events[i].time = t; app.events[i].updated = "just now"
            if app.saved.contains(e.id) { app.alerts.insert(AlertItem(title: "Updated: \(name)", body: "\(d) · \(t) · \(place)", when: "Just now", isNew: true, icon: "pencil"), at: 0) }
        } else {
            app.events.insert(Event(id: UUID().uuidString, title: name, date: d, time: t, place: place, organiser: "Waterway East RN", area: "Near me", distance: 300, ages: minAge...maxAge, cost: cost, stroller: stroller, nursing: nursing, type: "Outdoor", weekend: Calendar.current.isDateInWeekend(date), tint: Color(hex: 0xD7EAE7), lat: 1.4078, lon: 103.9048, updated: "just now", pin: String(name.prefix(10))), at: 0)
        }
        dismiss()
    }
}

struct OrgPoll: View {
    @Environment(AppState.self) var app
    var body: some View {
        let total = max(app.poll.reduce(0) { $0 + $1.votes }, 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("RUNNING · closes in 5 days · \(total) votes").font(.caption.bold()).foregroundStyle(Color.amber)
                Text("Which family activity should we run in December?").font(.title3.weight(.bold))
                ForEach(app.poll) { o in
                    let pct = o.votes * 100 / total
                    VStack(alignment: .leading, spacing: 4) {
                        HStack { Text(o.name).font(.subheadline); Spacer(); Text("\(pct)%").font(.subheadline.bold()) }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.fill); Capsule().fill(Color.brand).frame(width: g.size.width * CGFloat(pct) / 100)
                            }
                        }.frame(height: 10)
                    }
                }
                Text("Most votes from families with kids aged 4–6 · Waterway East").font(.footnote).foregroundStyle(Color.sub)
                SectionLabel("Resident suggestions")
                ForEach(["Weekend storytelling in Mandarin for 3–5 year olds", "Evening events after 7pm for working parents"], id: \.self) {
                    Text("“\($0)”").font(.subheadline).frame(maxWidth: .infinity, alignment: .leading).card()
                }
            }.padding(20)
        }.background(Color.page).navigationTitle("Poll results").navigationBarTitleDisplayMode(.inline)
    }
}

struct CancelEvent: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    let e: Event
    @State private var reason = "Bad weather"
    @State private var message = "Sorry, we're cancelling due to the weather forecast. We'll post a new date soon."
    var body: some View {
        Form {
            Section {
                Text(e.title).font(.headline)
                Text("\(e.date) · \(e.time.components(separatedBy: "–")[0]) · \(e.place)").font(.footnote).foregroundStyle(Color.sub)
                Text("\(app.saved.contains(e.id) ? 1 : 0) of your test families saved and \(app.going.contains(e.id) ? 1 : 0) are going. They'll all get an alert straight away.").font(.footnote)
            }
            Section("Reason") {
                Picker("Reason", selection: $reason) { ForEach(["Bad weather", "Venue no longer available", "Other"], id: \.self) { Text($0) } }.pickerStyle(.inline).labelsHidden()
            }
            Section("Message to families") { TextField("Message", text: $message, axis: .vertical).lineLimit(3...6) }
            Section {
                Button("Cancel & notify", role: .destructive) {
                    app.cancelled.insert(e.id)
                    app.alerts.insert(AlertItem(title: "Cancelled: \(e.title)", body: message, when: "Just now", isNew: true, icon: "xmark.circle"), at: 0)
                    dismiss()
                }
                Button("Keep event") { dismiss() }
            }
        }.navigationTitle("Cancel this event?").navigationBarTitleDisplayMode(.inline)
    }
}
