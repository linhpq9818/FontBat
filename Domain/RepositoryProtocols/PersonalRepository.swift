import Foundation

protocol PersonalRepository: Sendable {
    func load() async throws -> (library: PersonalLibrary, synced: Bool)
    func save(_ library: PersonalLibrary) async throws -> Bool
    func publishBattery(_ reading: BatteryReading) async throws
}
