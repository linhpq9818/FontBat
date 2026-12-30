import SwiftUI
import WidgetKit

struct DesignWidgetView: View {
    let entry: DesignEntry
    @Environment(\.widgetFamily) private var family
    var body: some View {
        let artwork = WidgetArtwork(
            design: entry.design, size: family.size, date: entry.date,
            battery: entry.battery, image: entry.image)
        artwork.containerBackground(for: .widget) { artwork.background }
    }
}
