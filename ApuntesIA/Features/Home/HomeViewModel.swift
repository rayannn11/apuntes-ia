import Foundation
import Observation
import SwiftData

/// Datos de la racha listos para pintar.
struct StreakInfo {
    let currentStreak: Int
    let studiedToday: Bool
    let week: [WeekDay]
}

struct WeekDay: Identifiable {
    let date: Date
    let letter: String
    let isDone: Bool
    let isToday: Bool

    var id: Date { date }
}

/// Lógica de la pantalla principal: saludo, búsqueda, recientes y racha.
@Observable
final class HomeViewModel {
    var searchText = ""
    var isShowingCreateSheet = false
    var isShowingNewNotebook = false
    var isShowingSettings = false

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: Saludo

    func greeting(at date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 6..<14: return "Buenos días"
        case 14..<21: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    // MARK: Búsqueda

    func filteredNotebooks(_ notebooks: [Notebook]) -> [Notebook] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return notebooks }
        return notebooks.filter { $0.title.localizedStandardContains(query) }
    }

    func matchingStudySets(in notebooks: [Notebook]) -> [StudySet] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return notebooks
            .flatMap(\.studySets)
            .filter { set in
                set.title.localizedStandardContains(query)
                    || set.sourceText.localizedStandardContains(query)
            }
            .sorted { $0.lastActivityDate > $1.lastActivityDate }
    }

    // MARK: Recientes

    func recentStudySets(in notebooks: [Notebook], limit: Int = 6) -> [StudySet] {
        let all = notebooks
            .flatMap(\.studySets)
            .sorted { $0.lastActivityDate > $1.lastActivityDate }
        return Array(all.prefix(limit))
    }

    // MARK: Racha

    func streak(from activities: [StudyActivity], now: Date = Date()) -> StreakInfo {
        let calendar = Calendar.current
        let studiedDays = Set(activities.map { calendar.startOfDay(for: $0.day) })
        let today = calendar.startOfDay(for: now)
        let studiedToday = studiedDays.contains(today)

        // Si hoy aún no ha estudiado, la racha cuenta desde ayer.
        var cursor = studiedToday ? today : (calendar.date(byAdding: .day, value: -1, to: today) ?? today)
        var count = 0
        while studiedDays.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        // Semana actual de lunes a domingo
        var mondayCalendar = Calendar(identifier: .gregorian)
        mondayCalendar.firstWeekday = 2
        mondayCalendar.timeZone = calendar.timeZone
        let weekStart = mondayCalendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let letters = ["L", "M", "X", "J", "V", "S", "D"]

        var week: [WeekDay] = []
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: weekStart) else { continue }
            let day = calendar.startOfDay(for: date)
            week.append(
                WeekDay(
                    date: day,
                    letter: letters[offset],
                    isDone: studiedDays.contains(day),
                    isToday: day == today
                )
            )
        }

        return StreakInfo(currentStreak: count, studiedToday: studiedToday, week: week)
    }
}
