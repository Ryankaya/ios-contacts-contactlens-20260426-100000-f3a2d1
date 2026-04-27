import Foundation
import Contacts
import ContactsUI
import Combine

enum AuthorizationState {
    case notDetermined, authorized, denied, restricted
}

@MainActor
final class ContactsViewModel: ObservableObject {
    @Published var contacts: [ContactModel] = []
    @Published var filteredContacts: [ContactModel] = []
    @Published var authorizationState: AuthorizationState = .notDetermined
    @Published var selectedGroup: ContactGroup = .all
    @Published var searchText: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var insights: [ContactInsight] = []
    @Published var organizationBreakdown: [(org: String, count: Int)] = []
    @Published var cityBreakdown: [(city: String, count: Int)] = []

    private let store = CNContactStore()
    private var cancellables = Set<AnyCancellable>()

    init() {
        setupSearch()
        checkAuthorization()
    }

    private func setupSearch() {
        Publishers.CombineLatest($searchText, $selectedGroup)
            .debounce(for: .milliseconds(200), scheduler: RunLoop.main)
            .sink { [weak self] search, group in
                self?.applyFilter(search: search, group: group)
            }
            .store(in: &cancellables)
    }

    func checkAuthorization() {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        updateAuthState(status)
    }

    func requestAccess() {
        Task {
            do {
                let granted = try await store.requestAccess(for: .contacts)
                if granted {
                    authorizationState = .authorized
                    await loadContacts()
                } else {
                    authorizationState = .denied
                }
            } catch {
                errorMessage = error.localizedDescription
                authorizationState = .denied
            }
        }
    }

    func loadContacts() async {
        isLoading = true
        errorMessage = nil

        let keys: [CNKeyDescriptor] = [
            CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactOrganizationNameKey as CNKeyDescriptor,
            CNContactJobTitleKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactPostalAddressesKey as CNKeyDescriptor,
            CNContactBirthdayKey as CNKeyDescriptor,
            CNContactNoteKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor,
            CNContactImageDataAvailableKey as CNKeyDescriptor,
            CNContactSocialProfilesKey as CNKeyDescriptor
        ]

        let request = CNContactFetchRequest(keysToFetch: keys)
        request.sortOrder = .givenName

        do {
            var fetched: [ContactModel] = []
            try store.enumerateContacts(with: request) { contact, _ in
                fetched.append(ContactModel.from(contact))
            }
            contacts = fetched
            applyFilter(search: searchText, group: selectedGroup)
            buildInsights()
        } catch {
            errorMessage = "Failed to load contacts: \(error.localizedDescription)"
        }

        isLoading = false
    }

    private func applyFilter(search: String, group: ContactGroup) {
        var result = contacts

        switch group {
        case .all: break
        case .withPhoto: result = result.filter { $0.imageData != nil }
        case .withBirthday: result = result.filter { $0.birthday != nil }
        case .highCompleteness: result = result.filter { $0.completenessScore >= 70 }
        case .organizations: result = result.filter { !$0.organization.isEmpty }
        }

        if !search.isEmpty {
            result = result.filter {
                $0.fullName.localizedCaseInsensitiveContains(search) ||
                $0.organization.localizedCaseInsensitiveContains(search) ||
                $0.primaryEmail?.localizedCaseInsensitiveContains(search) == true ||
                $0.primaryPhone?.contains(search) == true
            }
        }

        filteredContacts = result
    }

    private func buildInsights() {
        let total = contacts.count
        let withPhone = contacts.filter { !$0.phoneNumbers.isEmpty }.count
        let withEmail = contacts.filter { !$0.emailAddresses.isEmpty }.count
        let withPhoto = contacts.filter { $0.imageData != nil }.count
        let withBirthday = contacts.filter { $0.birthday != nil }.count
        let avgCompleteness = contacts.isEmpty ? 0 : contacts.reduce(0) { $0 + $1.completenessScore } / Double(total)

        insights = [
            ContactInsight(title: "Total Contacts", value: "\(total)", icon: "person.3.fill", color: "blue"),
            ContactInsight(title: "Have Phone", value: "\(withPhone)", icon: "phone.fill", color: "green"),
            ContactInsight(title: "Have Email", value: "\(withEmail)", icon: "envelope.fill", color: "orange"),
            ContactInsight(title: "Have Photo", value: "\(withPhoto)", icon: "photo.fill", color: "purple"),
            ContactInsight(title: "Have Birthday", value: "\(withBirthday)", icon: "gift.fill", color: "red"),
            ContactInsight(title: "Avg Completeness", value: String(format: "%.0f%%", avgCompleteness), icon: "star.fill", color: "yellow")
        ]

        let orgCounts = Dictionary(grouping: contacts.filter { !$0.organization.isEmpty }, by: \.organization)
            .map { (org: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
        organizationBreakdown = Array(orgCounts.prefix(8))

        let cityCounts = Dictionary(grouping: contacts.filter { $0.primaryCity?.isEmpty == false }, by: { $0.primaryCity! })
            .map { (city: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
        cityBreakdown = Array(cityCounts.prefix(8))
    }

    private func updateAuthState(_ status: CNAuthorizationStatus) {
        switch status {
        case .notDetermined: authorizationState = .notDetermined
        case .authorized: authorizationState = .authorized; Task { await loadContacts() }
        case .denied: authorizationState = .denied
        case .restricted: authorizationState = .restricted
        @unknown default: authorizationState = .denied
        }
    }
}
