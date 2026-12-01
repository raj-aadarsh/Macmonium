import SwiftUI

/// The on-screen harmonium keys: one octave, Sa to high Sa, played with Z X C V B N M and ",".
/// Each key shows its swara and the Mac key that plays it. Keys can also be clicked.
struct KeyboardView: View {
    var pressed: Set<Int>
    var enabled: Bool
    var onPress: (Int) -> Void = { _ in }
    var onRelease: (Int) -> Void = { _ in }

    static let keyWidth: CGFloat = 98
    static let keyHeight: CGFloat = 170

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<KeyMap.noteCount, id: \.self) { note in
                HarmoniumKey(note: note, down: pressed.contains(note))
                    .frame(width: Self.keyWidth, height: Self.keyHeight)
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { _ in onPress(note) }
                        .onEnded { _ in onRelease(note) })
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: 0x170C08)))
        .compositingGroup()   // dim the keyboard as one piece
        .saturation(enabled ? 1 : 0.55)
        .opacity(enabled ? 1 : 0.7)
        .animation(.easeOut(duration: 0.25), value: enabled)
    }
}

private struct HarmoniumKey: View {
    let note: Int
    let down: Bool

    private var ink: Color { down ? Color(hex: 0x8A3410) : Color(hex: 0x6E5A48) }

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 9,
                                           bottomTrailingRadius: 9, topTrailingRadius: 2, style: .continuous)
        ZStack(alignment: .bottom) {
            shape.fill(LinearGradient(colors: down ? [Color(hex: 0xFFE4B3), Color(hex: 0xFFB95E)]
                                                   : [Color(hex: 0xFFFDF8), Color(hex: 0xEADCC4)],
                                      startPoint: .top, endPoint: .bottom))
            shape.stroke(Color(hex: 0x2A160C).opacity(0.45), lineWidth: 1)
            VStack(spacing: 10) {
                VStack(spacing: 3) {
                    Circle()
                        .fill(Theme.coral)
                        .frame(width: 5, height: 5)
                        .opacity(Notes.isHigh(note) ? 1 : 0)
                    Text(Notes.swara(note))
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .foregroundStyle(Notes.isSa(note) ? Theme.coral : ink)
                }
                // The Mac key that plays it, drawn like a little keycap.
                Text(KeyMap.labels[note])
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                    .frame(width: 32, height: 28)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color(hex: 0x3A2214).opacity(down ? 0.14 : 0.07)))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color(hex: 0x3A2214).opacity(0.2)))
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 1.5)
        .shadow(color: down ? Theme.saffron.opacity(0.75) : .black.opacity(0.25), radius: down ? 10 : 1, y: down ? 0 : 1)
        .offset(y: down ? 2 : 0)
        .animation(.easeOut(duration: 0.06), value: down)
        .contentShape(Rectangle())
    }
}
