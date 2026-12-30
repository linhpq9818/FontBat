import SwiftUI
import WidgetKit

@main
struct FontBatWidgets: WidgetBundle {
    var body: some Widget { DesignWidget() }
}

struct DesignWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetDesign.kind, intent: DesignIntent.self, provider: DesignProvider())
        {
            DesignWidgetView(entry: $0)
        }
        .configurationDisplayName("FontBat")
        .description("Show a saved clock, calendar, photo, message, countdown or battery reading.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular,
            .accessoryInline,
        ])
        .contentMarginsDisabled()
    }
}
