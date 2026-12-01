import SwiftUI

/// The WeighPad window: a glowing digital display, a map of the trackpad showing your
/// finger, the three steps, and Start / Stop.
struct ScaleView: View {
    static let size = CGSize(width: 720, height: 624)
    let scale: Scale

    var body: some View {
        ZStack {
            Backdrop()
            VStack(spacing: 18) {
                Header(scale: scale)
                Display(scale: scale)
                HStack(spacing: 14) {
                    PadMap(scale: scale).frame(width: 290)
                    Steps(scale: scale)
                }
                .frame(height: 172)
                Controls(scale: scale)
            }
            .padding(.horizontal, 36)
            .padding(.top, 40)
            .padding(.bottom, 20)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Header

private enum Logo {
    static let image = AppIcon.image(size: 64)
}

private struct Header: View {
    let scale: Scale

    var body: some View {
        HStack(spacing: 14) {
            Image(nsImage: Logo.image)
                .resizable()
                .interpolation(.high)
                .frame(width: 54, height: 54)
                .shadow(color: Theme.teal.opacity(0.45), radius: 14, y: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text("WeighPad")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Theme.mint, Theme.sky], startPoint: .leading, endPoint: .trailing))
                Text(scale.isAvailable ? "Your trackpad is a scale" : "This Mac's trackpad can't sense weight")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
    }
}

// MARK: - Display

private struct Display: View {
    let scale: Scale

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(number)
                    .font(.system(size: 92, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [Theme.mint, Theme.teal], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Theme.mint.opacity(lit ? 0.5 : 0), radius: 16)
                Text("g")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.mint.opacity(0.75))
            }
            .opacity(lit ? 1 : 0.35)
            HStack(spacing: 8) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 8, height: 8)
                    .shadow(color: dotColor.opacity(0.8), radius: 4)
                Text(status)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(tooHeavy ? Theme.red : Theme.text.opacity(0.92))
            }
            Text(comparison ?? " ")
                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x0A1D26), Color(hex: 0x05121A)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.mint.opacity(lit ? 0.3 : 0.1), lineWidth: 1.2)
        )
        .shadow(color: Theme.mint.opacity(lit ? 0.12 : 0), radius: 24)
        .animation(.easeOut(duration: 0.25), value: lit)
    }

    private var showsLast: Bool { scale.phase == .waiting && scale.lastWeight != nil }
    private var lit: Bool { scale.isHolding || showsLast }
    private var tooHeavy: Bool { scale.phase == .weighing && scale.grams > Scale.tooHeavy }

    private var number: String {
        if scale.isHolding { return "\(Int(scale.grams.rounded()))" }
        if showsLast, let last = scale.lastWeight { return "\(last)" }
        return "0"
    }

    private var status: String {
        switch scale.phase {
        case .off:
            return scale.isAvailable ? "Press Start to weigh" : "No force-sensing trackpad found"
        case .waiting:
            return scale.lastWeight != nil ? "Last weight · rest your finger to weigh again" : "Rest one finger lightly on the trackpad"
        case .settling:
            return "Hold still… zeroing"
        case .ready:
            return "Zeroed — now place the object on the trackpad"
        case .weighing:
            if tooHeavy { return "Too heavy for the trackpad — please lift it off" }
            return scale.isStable ? "Stable" : "Measuring…"
        }
    }

    private var dotColor: Color {
        switch scale.phase {
        case .off: return Theme.muted.opacity(0.5)
        case .waiting, .settling: return Theme.amber
        case .ready: return Theme.mint
        case .weighing: return tooHeavy ? Theme.red : (scale.isStable ? Theme.mint : Theme.amber)
        }
    }

    private var comparison: String? {
        if scale.phase == .weighing && scale.isStable && !tooHeavy { return Comparison.describe(scale.grams) }
        if showsLast, let last = scale.lastWeight { return Comparison.describe(Double(last)) }
        return nil
    }
}

// MARK: - Cards

private struct Card<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title.uppercased(), systemImage: icon)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(Theme.muted.opacity(0.9))
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.045)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.08)))
    }
}

/// A map of the trackpad: where your finger is, glowing brighter the harder the press.
private struct PadMap: View {
    let scale: Scale

    var body: some View {
        let touch = scale.touch
        let force = scale.force
        Card(title: "Trackpad", icon: "hand.point.up.left") {
            Canvas { ctx, size in
                let width = min(size.width, size.height * 1.6)
                let pad = CGRect(x: (size.width - width) / 2, y: (size.height - width / 1.6) / 2,
                                 width: width, height: width / 1.6)
                let shape = Path(roundedRect: pad, cornerRadius: 12, style: .continuous)
                ctx.fill(shape, with: .color(Color.white.opacity(0.05)))
                ctx.stroke(shape, with: .color(Theme.mint.opacity(0.28)), lineWidth: 1.2)
                guard let touch else { return }
                let p = CGPoint(x: pad.minX + touch.x * pad.width, y: pad.maxY - touch.y * pad.height)
                let strength = min(1, max(0, force / 300))
                let r = 10 + strength * 28
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)),
                         with: .radialGradient(Gradient(colors: [Theme.mint.opacity(0.6), Theme.mint.opacity(0)]),
                                               center: p, startRadius: 0, endRadius: r))
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12)), with: .color(Theme.mint))
            }
            .overlay {
                if touch == nil {
                    Text(scale.isOn ? "Touch the trackpad" : "Off")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.muted.opacity(0.8))
                }
            }
        }
    }
}

private struct Steps: View {
    let scale: Scale

    var body: some View {
        Card(title: "How to weigh", icon: "scalemass") {
            VStack(alignment: .leading, spacing: 11) {
                StepRow(number: 1, text: "Rest one finger lightly on the trackpad", state: state(1))
                StepRow(number: 2, text: "Put the object on the trackpad and keep your finger still", state: state(2))
                StepRow(number: 3, text: "Read the weight once it says Stable", state: state(3))
            }
        }
    }

    private func state(_ step: Int) -> StepRow.Progress {
        let done: Int
        switch scale.phase {
        case .off: return .todo
        case .waiting, .settling: done = 0
        case .ready: done = 1
        case .weighing: done = scale.isStable ? 3 : 2
        }
        if step <= done { return .done }
        return step == done + 1 ? .active : .todo
    }
}

private struct StepRow: View {
    enum Progress { case todo, active, done }
    let number: Int
    let text: String
    let state: Progress

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle().fill(state == .done ? Theme.mint : (state == .active ? Theme.mint.opacity(0.18) : Color.white.opacity(0.07)))
                if state == .done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color(hex: 0x06231C))
                } else {
                    Text("\(number)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(state == .active ? Theme.mint : Theme.muted)
                }
            }
            .frame(width: 22, height: 22)
            Text(text)
                .font(.system(size: 12.5, weight: state == .active ? .semibold : .medium, design: .rounded))
                .foregroundStyle(state == .todo ? Theme.muted : Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .animation(.easeOut(duration: 0.2), value: state)
    }
}

// MARK: - Start / Stop

private struct Controls: View {
    let scale: Scale
    @State private var hover = false

    var body: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { scale.toggle() }
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: scale.isOn ? "stop.fill" : "scalemass.fill")
                        .font(.system(size: 13, weight: .heavy))
                    Text(scale.isOn ? "Stop" : "Start weighing")
                }
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(scale.isOn ? Theme.text : Color(hex: 0x06231C))
                .padding(.horizontal, 26)
                .padding(.vertical, 12)
                .background {
                    if scale.isOn {
                        Capsule().fill(Color.white.opacity(hover ? 0.13 : 0.08))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.2)))
                    } else {
                        Capsule().fill(LinearGradient(colors: [Theme.mint, Theme.teal], startPoint: .leading, endPoint: .trailing))
                            .shadow(color: Theme.teal.opacity(hover ? 0.7 : 0.45), radius: hover ? 18 : 12, y: 4)
                    }
                }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .keyboardShortcut(scale.isOn ? nil : .defaultAction)
            // While a finger rests on the pad, the object's weight can click the trackpad:
            // the button ignores those clicks.
            .disabled(scale.isHolding || !scale.isAvailable)
            .opacity(scale.isHolding ? 0.4 : 1)
            .scaleEffect(hover && !scale.isHolding ? 1.03 : 1)
            .animation(.easeOut(duration: 0.15), value: hover)
            .onHover { hover = $0 }
            .help(scale.isOn ? "Stop (Esc)" : "Start weighing (Return)")

            Text(hint)
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.muted.opacity(0.85))
        }
    }

    private var hint: String {
        if !scale.isOn { return "For light things — a coin, a letter, a ring, a fruit" }
        if scale.isHolding { return "Space zeroes again · lift your finger to stop" }
        return "Keep the pointer in this window while weighing · Esc stops"
    }
}

private struct Backdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0E1C2B), Color(hex: 0x070E17)], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.mint.opacity(0.14), .clear], center: .topLeading, startRadius: 10, endRadius: 520)
            RadialGradient(colors: [Theme.indigo.opacity(0.32), .clear], center: .bottomTrailing, startRadius: 10, endRadius: 560)
        }
        .ignoresSafeArea()
    }
}
