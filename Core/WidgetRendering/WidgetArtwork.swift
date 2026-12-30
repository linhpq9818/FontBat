import SwiftUI
import WidgetKit

extension WidgetFamily {
    var size: WidgetSize {
        switch self {
        case .systemMedium: .medium
        case .systemLarge: .large
        case .accessoryCircular: .circle
        case .accessoryRectangular: .rectangle
        case .accessoryInline: .inline
        default: .small
        }
    }
}

struct WidgetArtwork: View {
    let design: WidgetDesign
    let size: WidgetSize
    let date: Date
    let battery: BatteryReading?
    let image: UIImage?
    @Environment(\.widgetRenderingMode) private var mode

    private static let clockFonts: [WidgetSize: Font] = Dictionary(
        uniqueKeysWithValues: WidgetSize.allCases.map {
            ($0, Font.system(size: $0.accessory ? 22 : $0 == .large ? 76 : 42, weight: .bold))
        })
    private static let dateFont = Font.system(size: 64, weight: .bold)
    private static let compactDateFont = Font.system(size: 22, weight: .bold)

    private var face: Font.Design {
        switch design.face {
        case .system: .default
        case .mono: .monospaced
        case .serif: .serif
        case .rounded: .rounded
        }
    }
    private var alignment: Alignment {
        switch design.alignment {
        case .left: .leading
        case .right: .trailing
        case .center: .center
        }
    }
    private var ink: Color {
        size.accessory || mode != .fullColor ? .primary : design.text.tint
    }

    var body: some View {
        Group {
            if size == .inline {
                inline
            } else {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
                    .padding(size.accessory ? 2 : 14)
            }
        }
        .fontDesign(face)
        .foregroundStyle(ink)
        .multilineTextAlignment(
            design.alignment == .center ? .center : design.alignment == .left ? .leading : .trailing
        )
        .minimumScaleFactor(0.45)
    }

    var background: some View {
        WidgetBackground(size: size, color: design.background, gradient: design.gradient, image: image)
            .equatable()
    }

    @ViewBuilder private var clock: some View {
        if #available(iOS 18, *) {
            Text(.currentDate, format: Date.FormatStyle().hour().minute())
        } else {
            Text(date, style: .time)
        }
    }

    @ViewBuilder private var inline: some View {
        switch design.template {
        case .digital: clock
        case .date, .calendar: Text(date, format: .dateTime.weekday().month().day())
        case .countdown:
            if date >= design.deadline { Text("Reached") } else { Text(design.deadline, style: .relative) }
        case .battery:
            if let battery {
                Text("\(battery.percent)% · \(battery.recorded.formatted(date: .omitted, time: .shortened))")
            } else {
                Text("Battery unavailable")
            }
        default: Text(verbatim: design.content).lineLimit(1)
        }
    }

    @ViewBuilder private var content: some View {
        switch design.template {
        case .digital:
            VStack(
                alignment: alignment == .leading ? .leading : alignment == .trailing ? .trailing : .center,
                spacing: 4
            ) {
                clock.font(Self.clockFonts[size])
                    .lineLimit(1)
                if size != .circle { Text(date, format: .dateTime.weekday().month().day()).font(.caption) }
            }
        case .analog:
            AnalogDial(date: date, ink: ink).aspectRatio(1, contentMode: .fit)
        case .date:
            VStack(spacing: 2) {
                Text(date, format: .dateTime.day()).font(
                    size.accessory ? Self.compactDateFont : Self.dateFont)
                Text(date, format: .dateTime.weekday(.abbreviated).month(.abbreviated)).font(.caption)
            }
        case .calendar:
            MonthGrid(date: date, ink: ink)
        case .photo:
            if image == nil {
                Label("Photo unavailable", systemImage: "photo")
            } else if !design.content.isEmpty {
                Text(verbatim: design.content).font(.title3.bold()).lineLimit(3)
            }
        case .text, .quote:
            Text(verbatim: design.template == .quote ? "“" + design.content + "”" : design.content)
                .font(.system(size: size.accessory ? 16 : size == .large ? 42 : 24, weight: .semibold))
                .lineLimit(size.accessory ? 2 : size == .large ? 10 : 5)
        case .countdown:
            VStack(
                alignment: alignment == .leading ? .leading : alignment == .trailing ? .trailing : .center,
                spacing: 4
            ) {
                if !design.content.isEmpty { Text(verbatim: design.content).font(.caption).lineLimit(1) }
                if date >= design.deadline {
                    Text("Reached").bold()
                } else {
                    Text(timerInterval: date...design.deadline, countsDown: true).font(.title2.bold())
                        .lineLimit(1)
                }
            }
        case .battery:
            if let battery {
                VStack(
                    alignment: alignment == .leading
                        ? .leading : alignment == .trailing ? .trailing : .center, spacing: 4
                ) {
                    Text("\(battery.percent)%").font(.title.bold())
                    Text(battery.recorded, format: .dateTime.month().day().hour().minute()).font(.caption2)
                        .lineLimit(2)

                }
            } else {
                Text("Open FontBat for a battery reading").font(.caption)
            }
        }
    }
}

private struct WidgetBackground: View, Equatable {
    let size: WidgetSize
    let color: RGB
    let gradient: RGB?
    let image: UIImage?

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.size == rhs.size && lhs.color == rhs.color && lhs.gradient == rhs.gradient
            && lhs.image === rhs.image
    }

    var body: some View {
        if size.accessory {
            if size == .circle { AccessoryWidgetBackground() }
        } else {
            ZStack {
                LinearGradient(
                    colors: [color.tint, gradient?.tint ?? color.tint],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                if let image {
                    GeometryReader { proxy in
                        Image(uiImage: image).resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                    }
                }
            }
        }
    }
}

private struct AnalogDial: View {
    let date: Date
    let ink: Color
    var body: some View {
        let time = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minute = Double(time.minute ?? 0)
        let hour = Double(time.hour ?? 0)
        Canvas { context, size in
            let r = min(size.width, size.height) / 2
            context.translateBy(x: size.width / 2, y: size.height / 2)
            for _ in 0..<12 {
                var mark = Path()
                mark.move(to: CGPoint(x: 0, y: -r * 0.9))
                mark.addLine(to: CGPoint(x: 0, y: -r * 0.76))
                context.stroke(mark, with: .color(ink), lineWidth: r * 0.035)
                context.rotate(by: .degrees(30))
            }
            for (angle, length) in [(hour * 30 + minute / 2, 0.53), (minute * 6, 0.72)] {
                var hand = Path()
                hand.move(to: .zero)
                hand.addLine(to: CGPoint(x: 0, y: -r * length))
                context.stroke(
                    hand.applying(CGAffineTransform(rotationAngle: angle * .pi / 180)),
                    with: .color(ink), style: StrokeStyle(lineWidth: r * 0.06, lineCap: .round))
            }
        }
        .accessibilityLabel(date.formatted(date: .omitted, time: .shortened))
    }
}

private struct MonthGrid: View {
    let date: Date
    let ink: Color
    var body: some View {
        let calendar = Calendar.current
        let days = calendar.range(of: .day, in: .month, for: date)?.count ?? 0
        let start = calendar.dateInterval(of: .month, for: date)?.start ?? date
        let offset = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let today = calendar.component(.day, from: date)
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        GeometryReader { proxy in
            let cell = min(proxy.size.width / 7, proxy.size.height / 8)
            VStack(spacing: 0) {
                Text(date, format: .dateTime.month(.wide).year()).font(
                    .system(size: cell * 0.83, weight: .bold)
                )
                .lineLimit(1).frame(height: cell)
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { n in
                        Text(symbols[(n + calendar.firstWeekday - 1) % 7])
                            .frame(width: cell, height: cell)
                    }
                }
                ForEach(0..<6, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { column in
                            let day = row * 7 + column - offset + 1
                            Text(day > 0 && day <= days ? String(day) : "")
                                .frame(width: cell, height: cell)
                                .background(day == today ? ink.opacity(0.35) : .clear, in: Circle())
                        }
                    }
                }
            }.font(.system(size: cell * 0.65)).frame(maxWidth: .infinity)
        }
    }
}
