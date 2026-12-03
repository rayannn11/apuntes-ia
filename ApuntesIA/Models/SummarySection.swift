import Foundation
import SwiftData

/// Una sección del resumen inteligente. `body` admite Markdown (**negrita**, *cursiva*).
@Model
final class SummarySection {
    var heading: String = ""
    var body: String = ""
    var keyPoints: [String] = []
    var order: Int = 0

    var studySet: StudySet?

    init(heading: String, body: String, keyPoints: [String] = [], order: Int = 0) {
        self.heading = heading
        self.body = body
        self.keyPoints = keyPoints
        self.order = order
    }
}
