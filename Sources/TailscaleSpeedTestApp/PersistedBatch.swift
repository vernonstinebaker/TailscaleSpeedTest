import Foundation
import SwiftData
import TailscaleSpeedTestCore

@Model
class PersistedBatch {
    @Attribute(.unique)
    var id: UUID
    var createdAt: Date
    var jsonData: Data

    init(batch: BenchmarkBatch) throws {
        id = batch.id
        createdAt = batch.createdAt
        jsonData = try JSONEncoder().encode(batch)
    }

    func benchmarkBatch() throws -> BenchmarkBatch {
        try JSONDecoder().decode(BenchmarkBatch.self, from: jsonData)
    }
}
