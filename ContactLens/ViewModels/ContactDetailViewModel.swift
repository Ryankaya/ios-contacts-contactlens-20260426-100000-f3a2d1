import Foundation
import Contacts
import ContactsUI

@MainActor
final class ContactDetailViewModel: ObservableObject {
    @Published var contact: ContactModel
    @Published var showContactCard = false

    init(contact: ContactModel) {
        self.contact = contact
    }

    var completenessLabel: String {
        switch contact.completenessScore {
        case 80...: return "Excellent"
        case 60..<80: return "Good"
        case 40..<60: return "Fair"
        default: return "Incomplete"
        }
    }

    var completenessColor: String {
        switch contact.completenessScore {
        case 80...: return "green"
        case 60..<80: return "blue"
        case 40..<60: return "orange"
        default: return "red"
        }
    }

    var birthdayString: String? {
        guard let bd = contact.birthday,
              let month = bd.month, let day = bd.day else { return nil }
        let cal = Calendar.current
        var comps = DateComponents()
        comps.month = month
        comps.day = day
        guard let date = cal.date(from: comps) else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d"
        return formatter.string(from: date)
    }

    var upcomingBirthday: Bool {
        guard let bd = contact.birthday,
              let month = bd.month, let day = bd.day else { return false }
        let now = Calendar.current
        let today = now.dateComponents([.month, .day], from: Date())
        guard let todayMonth = today.month, let todayDay = today.day else { return false }
        let daysUntil = (month - todayMonth) * 30 + (day - todayDay)
        return daysUntil >= 0 && daysUntil <= 30
    }

    func openInContacts(store: CNContactStore) {
        showContactCard = true
    }
}
