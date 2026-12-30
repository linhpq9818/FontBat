import UIKit
import WidgetKit

struct DesignEntry: TimelineEntry, Sendable {
    let date: Date
    let design: WidgetDesign
    let battery: BatteryReading?
    let image: UIImage?
}
