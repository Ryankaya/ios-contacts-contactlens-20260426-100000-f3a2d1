import Foundation
import Contacts

struct ContactModel: Identifiable, Equatable {
    let id: String
    let fullName: String
    let givenName: String
    let familyName: String
    let organization: String
    let jobTitle: String
    let phoneNumbers: [LabeledValue]
    let emailAddresses: [LabeledValue]
    let postalAddresses: [PostalAddressValue]
    let birthday: DateComponents?
    let note: String
    let imageData: Data?
    let socialProfiles: [LabeledValue]

    var completenessScore: Double {
        var score = 0.0
        if !fullName.isEmpty { score += 20 }
        if !phoneNumbers.isEmpty { score += 20 }
        if !emailAddresses.isEmpty { score += 20 }
        if !organization.isEmpty { score += 15 }
        if imageData != nil { score += 15 }
        if birthday != nil { score += 10 }
        return score
    }

    var initials: String {
        let g = givenName.first.map(String.init) ?? ""
        let f = familyName.first.map(String.init) ?? ""
        return (g + f).isEmpty ? "?" : (g + f)
    }

    var primaryPhone: String? { phoneNumbers.first?.value }
    var primaryEmail: String? { emailAddresses.first?.value }
    var primaryCity: String? { postalAddresses.first?.city }

    static func from(_ contact: CNContact) -> ContactModel {
        ContactModel(
            id: contact.identifier,
            fullName: CNContactFormatter.string(from: contact, style: .fullName) ?? "",
            givenName: contact.givenName,
            familyName: contact.familyName,
            organization: contact.organizationName,
            jobTitle: contact.jobTitle,
            phoneNumbers: contact.phoneNumbers.map {
                LabeledValue(label: CNLabeledValue<CNPhoneNumber>.localizedString(forLabel: $0.label ?? ""), value: $0.value.stringValue)
            },
            emailAddresses: contact.emailAddresses.map {
                LabeledValue(label: CNLabeledValue<NSString>.localizedString(forLabel: $0.label ?? ""), value: $0.value as String)
            },
            postalAddresses: contact.postalAddresses.map {
                PostalAddressValue(
                    label: CNLabeledValue<CNPostalAddress>.localizedString(forLabel: $0.label ?? ""),
                    street: $0.value.street,
                    city: $0.value.city,
                    state: $0.value.state,
                    country: $0.value.country
                )
            },
            birthday: contact.birthday,
            note: contact.note,
            imageData: contact.imageDataAvailable ? contact.thumbnailImageData : nil,
            socialProfiles: contact.socialProfiles.map {
                LabeledValue(label: $0.value.service, value: $0.value.username)
            }
        )
    }
}

struct LabeledValue: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let value: String
}

struct PostalAddressValue: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let street: String
    let city: String
    let state: String
    let country: String
}

enum ContactGroup: String, CaseIterable, Identifiable {
    case all = "All"
    case withPhoto = "Has Photo"
    case withBirthday = "Has Birthday"
    case highCompleteness = "Complete"
    case organizations = "Organizations"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return "person.3"
        case .withPhoto: return "photo"
        case .withBirthday: return "gift"
        case .highCompleteness: return "star.circle"
        case .organizations: return "building.2"
        }
    }
}

struct ContactInsight: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let icon: String
    let color: String
}
