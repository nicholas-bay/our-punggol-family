import SwiftUI

struct Flow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(proposal.width ?? .infinity, subviews).size
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, p) in zip(subviews, layout(b.width, subviews).points) { s.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) }
    }
    private func layout(_ w: CGFloat, _ subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxW: CGFloat = 0
        var pts: [CGPoint] = []
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > w && x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            pts.append(CGPoint(x: x, y: y))
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxW = max(maxW, x - spacing)
        }
        return (CGSize(width: maxW, height: y + rowH), pts)
    }
}

/// Selectable pill (preferences, filters).
struct Chip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).frame(minHeight: 40)
                .background(on ? Color.brand : Color.white, in: Capsule())
                .foregroundStyle(on ? .white : .primary)
                .overlay(Capsule().stroke(on ? Color.brand : Color.line))
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct ChipGroup: View {
    let options: [String]
    @Binding var selection: Set<String>
    var single = false
    var body: some View {
        Flow {
            ForEach(options, id: \.self) { o in
                Chip(text: o, on: selection.contains(o)) {
                    if single { selection = [o] }
                    else if selection.contains(o) { selection.remove(o) } else { selection.insert(o) }
                }
            }
        }
    }
}

struct Tag: View {
    let text: String
    var warn = false
    var body: some View {
        Text(text).font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3)
            .background(warn ? Color.amberSoft : Color.fill, in: RoundedRectangle(cornerRadius: 6))
            .foregroundStyle(warn ? Color(hex: 0x92400E) : .primary)
    }
}

struct PrimaryButton: View {
    let title: String
    var role: ButtonRole? = nil
    var filled = true
    let action: () -> Void
    var body: some View {
        Button(role: role, action: action) {
            Text(title).font(.body.weight(.bold)).frame(maxWidth: .infinity, minHeight: 50)
                .background(filled ? (role == .destructive ? Color.red : Color.brand) : Color.white, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(filled ? .white : (role == .destructive ? .red : Color.brand))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(filled ? .clear : Color.line))
        }.buttonStyle(.plain)
    }
}

extension View {
    func card() -> some View {
        padding(12).background(.white, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.line))
    }
    func eventDestination() -> some View {
        navigationDestination(for: String.self) { EventDetail(id: $0) }
    }
}

struct SectionLabel: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View { Text(text).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, alignment: .leading) }
}

struct EventCard: View {
    @Environment(AppState.self) var app
    let e: Event
    var body: some View {
        NavigationLink(value: e.id) {
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 10).fill(e.tint).frame(width: 84, height: 84)
                    .overlay(Image(systemName: "photo").foregroundStyle(Color.sub.opacity(0.6)))
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.title).font(.subheadline.weight(.bold)).multilineTextAlignment(.leading)
                    Text("\(e.date) · \(e.time)").font(.caption).foregroundStyle(Color.sub)
                    Text("\(e.place) · \(e.distLabel)").font(.caption).foregroundStyle(Color.sub)
                    Flow(spacing: 6) {
                        Tag(text: e.agesLabel); Tag(text: e.costLabel)
                        if e.stroller { Tag(text: "Stroller OK") }
                        if let r = e.registerBy { Tag(text: "Register by \(r)", warn: true) }
                    }
                    if let n = e.note { Text(n).font(.caption.weight(.semibold)).foregroundStyle(Color.amber) }
                    else if e.going > 0 { Text("\(e.going) nearby families going").font(.caption.weight(.semibold)).foregroundStyle(Color.amber) }
                }
                Spacer(minLength: 0)
            }.card()
        }.buttonStyle(.plain)
    }
}
