import SwiftUI

struct WelcomeView: View {
    @Environment(AppState.self) var app
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Image(systemName: "house.and.flag.fill").font(.system(size: 30)).foregroundStyle(.white)
                .frame(width: 64, height: 64).background(Color.brand, in: RoundedRectangle(cornerRadius: 18))
            Text("Our Punggol Family").font(.largeTitle.weight(.heavy))
            Text("Find, plan and join neighbourhood events for your young children, and meet the families next door.").foregroundStyle(Color.sub)
            VStack(alignment: .leading, spacing: 14) {
                row("square.stack.3d.up", "Every Punggol family event, one feed", "From CC programmes to block-level RN activities")
                row("bell", "Reminders so you never miss out", "Event day, registration deadlines and changes")
                row("person.2", "Go together with neighbours", "See who nearby is going, if you choose to")
            }.padding(.top, 6)
            Spacer()
            NavigationLink { PreferencesView(onboarding: true) } label: {
                Text("Continue with Singpass").font(.body.weight(.bold)).frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.brand, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
            }
            PrimaryButton(title: "I'm an organiser", filled: false) { app.onboarded = true; app.organiser = true }
            Text("Singpass verifies you're a resident. Your children's ages and home area are only used to personalise your feed, never shown to others.")
                .font(.caption).foregroundStyle(Color.sub)
        }
        .padding(24).background(Color.page).navigationBarHidden(true)
    }
    func row(_ icon: String, _ t: String, _ s: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(Color.brand).frame(width: 40, height: 40).background(Color.brandSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) { Text(t).font(.subheadline.weight(.bold)); Text(s).font(.caption).foregroundStyle(Color.sub) }
        }
    }
}

struct PreferencesView: View {
    @Environment(AppState.self) var app
    @Environment(\.dismiss) var dismiss
    var onboarding = false
    var body: some View {
        @Bindable var app = app
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if onboarding { Text("Step 1 of 2").font(.caption.weight(.semibold)).foregroundStyle(Color.sub) }
                Text("Tell us about your family").font(.title.weight(.heavy))
                Text("We use this to show events that suit your kids. Only you can see it, and you can change it anytime.").foregroundStyle(Color.sub)
                SectionLabel("Children's ages")
                ChipGroup(options: ["Under 1", "2–3", "4–6", "7–9", "10–12"], selection: $app.childAges)
                SectionLabel("Interests")
                ChipGroup(options: ["Outdoor & nature", "Arts & craft", "Sports", "Music", "Storytelling", "Festive"], selection: $app.interests)
                SectionLabel("Home area")
                Flow {
                    ForEach(["Waterway East", "Punggol Coast", "Matilda", "Northshore"], id: \.self) { a in
                        Chip(text: a, on: app.homeArea == a) { app.homeArea = a }
                    }
                }
                Text("Used to sort events by distance. Exact address is never shown.").font(.caption).foregroundStyle(Color.sub)
                SectionLabel("When are you usually free?")
                ChipGroup(options: ["Weekday eve", "Sat / Sun AM", "Sat / Sun PM"], selection: $app.freeTimes)
                PrimaryButton(title: onboarding ? "Show my events" : "Save") {
                    if onboarding { app.onboarded = true } else { dismiss() }
                }.padding(.top, 8)
            }.padding(20)
        }
        .background(Color.page)
        .toolbar { if onboarding { ToolbarItem(placement: .topBarTrailing) { Button("Skip") { app.onboarded = true } } } }
        .navigationBarTitleDisplayMode(.inline)
    }
}
