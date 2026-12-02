import Foundation

struct Note: Codable {
    let id: String
    var text: String
    let date: Date

    init(id: String, text: String, date: Date) {
        self.id = id
        self.text = text
        self.date = date
    }

    init(text: String) {
        self.init(id: UUID().uuidString, text: text, date: Date())
    }
}

struct TaskItem: Codable {
    let id: String
    var title: String
    var lastDone: Date?

    init(id: String, title: String, lastDone: Date?) {
        self.id = id
        self.title = title
        self.lastDone = lastDone
    }

    init(title: String) {
        self.init(id: UUID().uuidString, title: title, lastDone: nil)
    }

    var isDoneToday: Bool {
        guard let lastDone = lastDone else { return false }
        return Calendar.current.isDateInToday(lastDone)
    }
}
