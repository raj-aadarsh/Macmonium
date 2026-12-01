import SwiftUI

/// The Macmonium window: a harmonium on a warm stage, with the bellows (your lid),
/// the air gauge, the notes you're playing in sargam, and the keys.
struct HarmoniumView: View {
    static let size = CGSize(width: 960, height: 590)
    let model: Harmonium

    var body: some View {
        ZStack {
            Backdrop()
            VStack(spacing: 18) {
                Header(model: model)
                HStack(spacing: 14) {
                    BellowsCard(model: model).frame(width: 250)
                    AirCard(model: model)
                    NowPlayingCard(model: model).frame(width: 250)
                }
                .frame(height: 138)
                HarmoniumCase(model: model)
                Hints(model: model)
            }
            .padding(.horizontal, 36)
            .padding(.top, 40)
            .padding(.bottom, 22)
        }
        .frame(width: HarmoniumView.size.width, height: HarmoniumView.size.height)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Header

private enum Logo {
    static let image = AppIcon.image(size: 64)
}

private struct Header: View {
    let model: Harmonium

    var body: some View {
        HStack(spacing: 16) {
            Image(nsImage: Logo.image)
                .resizable()
                .interpolation(.high)
                .frame(width: 58, height: 58)
                .shadow(color: Theme.coral.opacity(0.45), radius: 14, y: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text("Macmonium")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Theme.saffron, Theme.coral], startPoint: .leading, endPoint: .trailing))
                Text(model.isPlaying ? "Your MacBook is a harmonium — play away!" : "Turn your MacBook into a harmonium")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            PlayButton(model: model)
        }
    }
}

private struct PlayButton: View {
    let model: Harmonium
    @State private var hover = false
    @State private var bounce = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { model.toggle() }
        } label: {
            HStack(spacing: 9) {
                Image(systemName: model.isPlaying ? "stop.fill" : "play.fill")
                    .font(.system(size: 13, weight: .heavy))
                Text(model.isPlaying ? "Stop" : "Start playing")
            }
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(model.isPlaying ? Theme.cream : Color(hex: 0x2A0E12))
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background {
                if model.isPlaying {
                    Capsule().fill(Color.white.opacity(hover ? 0.13 : 0.08))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.2)))
                } else {
                    Capsule().fill(LinearGradient(colors: [Theme.saffron, Theme.coral], startPoint: .leading, endPoint: .trailing))
                        .shadow(color: Theme.coral.opacity(hover ? 0.7 : 0.45), radius: hover ? 18 : 12, y: 4)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.defaultAction)
        .scaleEffect(bounce ? 1.1 : (hover ? 1.03 : 1))
        .animation(.spring(response: 0.22, dampingFraction: 0.45), value: bounce)
        .animation(.easeOut(duration: 0.15), value: hover)
        .onHover { hover = $0 }
        .onChange(of: model.startNudges) {
            bounce = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(180))
                bounce = false
            }
        }
        .help(model.isPlaying ? "Stop (Esc)" : "Start playing (Return)")
    }
}

// MARK: - Cards

private struct Card<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title.uppercased(), systemImage: icon)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(Theme.muted.opacity(0.85))
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.09)))
    }
}

private struct BellowsCard: View {
    let model: Harmonium

    var body: some View {
        Card(title: "Bellows · your lid", icon: "wind") {
            HStack(alignment: .center, spacing: 12) {
                BellowsFan(opening: opening)
                    .frame(width: 118, height: 82)
                    .opacity(model.isPlaying ? 1 : 0.7)
                VStack(alignment: .leading, spacing: 3) {
                    Text(angleText)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.cream)
                    Text(caption)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(model.pumping ? Theme.saffron : Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxHeight: .infinity)
        }
    }

    /// How wide the drawn bellows open: follows the real lid.
    private var opening: Double {
        guard let a = model.lidAngle else { return 0.55 }
        return min(1, max(0, (Double(a) - 40) / 100))
    }

    private var angleText: String {
        guard model.hasLidSensor, let a = model.lidAngle else { return "—" }
        return "\(a)°"
    }

    private var caption: String {
        if !model.hasLidSensor { return "No lid sensor" }
        if !model.isPlaying { return "Lid angle" }
        return model.pumping ? "Pumping!" : "Rock it gently"
    }
}

/// Pleated bellows fanning out from a hinge, like a harmonium's — and like a MacBook's lid.
private struct BellowsFan: View {
    var opening: Double   // 0 closed … 1 wide open

    var body: some View {
        Canvas { ctx, size in
            let hinge = CGPoint(x: 8, y: size.height - 9)
            let reach = size.width - 12
            let angle = (10 + opening * 42) * .pi / 180
            let folds = 6
            var outer: [CGPoint] = []
            for i in 0...(folds * 2) {
                let a = angle * Double(i) / Double(folds * 2)
                let r = reach * (i.isMultiple(of: 2) ? 0.98 : 0.86)
                outer.append(CGPoint(x: hinge.x + cos(a) * r, y: hinge.y - sin(a) * r))
            }
            for i in 0..<(outer.count - 1) {
                var pleat = Path()
                pleat.move(to: hinge)
                pleat.addLine(to: outer[i])
                pleat.addLine(to: outer[i + 1])
                pleat.closeSubpath()
                ctx.fill(pleat, with: .color(i.isMultiple(of: 2) ? Color(hex: 0xB12F4D) : Color(hex: 0x6E1230)))
            }
            var edge = Path()
            edge.addLines(outer)
            ctx.stroke(edge, with: .color(Color(hex: 0xFCE8C2)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            for a in [0, angle] {
                let board = Path(roundedRect: CGRect(x: -3, y: -3, width: reach + 6, height: 6), cornerRadius: 3)
                    .applying(CGAffineTransform(rotationAngle: -a))
                    .applying(CGAffineTransform(translationX: hinge.x, y: hinge.y))
                ctx.fill(board, with: .linearGradient(Gradient(colors: [Color(hex: 0xF4F5F8), Color(hex: 0xAEB2BC)]),
                                                      startPoint: hinge, endPoint: CGPoint(x: hinge.x + reach, y: hinge.y)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: hinge.x - 4.5, y: hinge.y - 4.5, width: 9, height: 9)), with: .color(Theme.brass))
        }
    }
}

private struct AirCard: View {
    let model: Harmonium

    var body: some View {
        Card(title: "Air in the bellows", icon: "gauge.with.dots.needle.67percent") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(Int((model.air * 100).rounded()))%")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.cream)
                    Spacer()
                    if model.pumping {
                        Label("Pumping", systemImage: "arrow.up.and.down")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.saffron)
                    }
                }
                AirBar(level: model.air, glowing: model.pumping)
                Text(message)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(warning ? Theme.saffron : Theme.muted)
                    .lineLimit(2)
            }
        }
    }

    private var warning: Bool { model.isPlaying && model.hasLidSensor && model.air < 0.08 }

    private var message: String {
        if !model.isPlaying { return "Press Start, then rock the lid to fill the bellows." }
        if !model.hasLidSensor { return "This Mac has no lid sensor, so the bellows stay full." }
        if model.air < 0.08 {
            return model.pressed.isEmpty ? "Empty — rock the lid to pump some air in." : "Out of air! Rock the lid to keep it singing."
        }
        if model.pumping { return "Lovely — keep a gentle rhythm going." }
        return "The air runs out as you play — keep the lid moving."
    }
}

private struct AirBar: View {
    var level: Double
    var glowing: Bool

    var body: some View {
        GeometryReader { g in
            let width = g.size.width * min(1, max(0, level))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                LinearGradient(colors: Theme.flame, startPoint: .leading, endPoint: .trailing)
                    .mask(alignment: .leading) { Capsule().frame(width: max(level > 0.004 ? 12 : 0, width)) }
                    .shadow(color: Theme.coral.opacity(glowing ? 0.8 : 0.4), radius: glowing ? 10 : 6)
            }
        }
        .frame(height: 14)
    }
}

private struct NowPlayingCard: View {
    let model: Harmonium

    var body: some View {
        Card(title: "Now playing", icon: "music.note") {
            let notes = model.pressed.sorted()
            if notes.isEmpty {
                Text(model.isPlaying ? "Play some keys…" : "Sa Re Ga Ma Pa Dha Ni Sa")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted.opacity(0.7))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(alignment: .center, spacing: 12) {
                    ForEach(notes.prefix(4), id: \.self) { SwaraView(note: $0) }
                    if notes.count > 4 {
                        Text("+\(notes.count - 4)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

/// A note in sargam, with its Western name below. High Sa has a dot above.
private struct SwaraView: View {
    let note: Int

    var body: some View {
        VStack(spacing: 3) {
            Circle().fill(Theme.saffron).frame(width: 5, height: 5)
                .opacity(Notes.isHigh(note) ? 1 : 0)
            Text(Notes.swara(note))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.cream)
            Text(Notes.name(note))
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.muted)
        }
    }
}

// MARK: - The harmonium itself

private struct HarmoniumCase: View {
    let model: Harmonium

    var body: some View {
        VStack(spacing: 10) {
            Grille()
                .frame(height: 14)
                .padding(.horizontal, 10)
            KeyboardView(pressed: model.pressed, enabled: model.isPlaying,
                         onPress: { model.mouseDown($0) }, onRelease: { model.mouseUp($0) })
                .overlay {
                    if model.isPlaying && !model.isFocused {
                        Text("Click here to keep playing")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.cream)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(Color.black.opacity(0.7)))
                            .allowsHitTesting(false)
                    }
                }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 18)
        .background(WoodPanel())
    }
}

/// The brass lattice (jaali) along the top of a harmonium's front.
private struct Grille: View {
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 18
            let count = Int(size.width / step)
            let startX = (size.width - CGFloat(count - 1) * step) / 2
            let mid = size.height / 2
            for i in 0..<count {
                let x = startX + CGFloat(i) * step
                var diamond = Path()
                diamond.move(to: CGPoint(x: x, y: mid - 6))
                diamond.addLine(to: CGPoint(x: x + 6, y: mid))
                diamond.addLine(to: CGPoint(x: x, y: mid + 6))
                diamond.addLine(to: CGPoint(x: x - 6, y: mid))
                diamond.closeSubpath()
                ctx.stroke(diamond, with: .color(Theme.brass.opacity(0.55)), lineWidth: 1.2)
                ctx.fill(Path(ellipseIn: CGRect(x: x - 1.5, y: mid - 1.5, width: 3, height: 3)), with: .color(Theme.brass.opacity(0.85)))
            }
        }
    }
}

/// Polished rosewood with a brass inlay.
private struct WoodPanel: View {
    var body: some View {
        let outer = RoundedRectangle(cornerRadius: 22, style: .continuous)
        ZStack {
            outer.fill(LinearGradient(colors: [Color(hex: 0x8C5631), Color(hex: 0x6A3B1F), Color(hex: 0x4A2713)],
                                      startPoint: .top, endPoint: .bottom))
            Canvas { ctx, size in
                let lines = 34
                for i in 0..<lines {
                    let y0 = CGFloat(i) / CGFloat(lines) * size.height + sin(Double(i) * 1.7) * 2
                    var grain = Path()
                    grain.move(to: CGPoint(x: 0, y: y0))
                    var x: CGFloat = 0
                    while x < size.width {
                        x += 24
                        grain.addLine(to: CGPoint(x: x, y: y0 + sin(x / 70 + CGFloat(i)) * 2.5))
                    }
                    ctx.stroke(grain, with: .color(.black.opacity(0.05 + 0.04 * Double(i % 3))), lineWidth: 1)
                }
            }
            .clipShape(outer)
            outer.fill(LinearGradient(colors: [.white.opacity(0.08), .clear], startPoint: .top, endPoint: .center))
            outer.strokeBorder(LinearGradient(colors: [Color(hex: 0xEBC373), Color(hex: 0x9C6B2A)], startPoint: .top, endPoint: .bottom), lineWidth: 2)
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.3), lineWidth: 1)
                .padding(7)
        }
        .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
    }
}

// MARK: - Hints and backdrop

private struct Hints: View {
    let model: Harmonium

    var body: some View {
        HStack(spacing: 22) {
            Label(model.hasLidSensor ? "Rock the lid gently to pump air" : "Just play — the bellows stay full", systemImage: "laptopcomputer")
            Label("Z X C V B N M ,  play Sa to high Sa", systemImage: "keyboard")
            Label("Esc stops", systemImage: "escape")
        }
        .font(.system(size: 11.5, weight: .medium, design: .rounded))
        .foregroundStyle(Theme.muted.opacity(0.85))
        .frame(maxWidth: .infinity)
    }
}

private struct Backdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2B1218), Color(hex: 0x170A0F)], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.saffron.opacity(0.2), .clear], center: .topLeading, startRadius: 10, endRadius: 520)
            RadialGradient(colors: [Theme.maroon.opacity(0.35), .clear], center: .bottomTrailing, startRadius: 10, endRadius: 620)
        }
        .ignoresSafeArea()
    }
}
