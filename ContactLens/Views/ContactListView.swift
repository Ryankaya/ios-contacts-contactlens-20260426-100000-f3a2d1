import SwiftUI
import Contacts
import ContactsUI

struct ContactListView: View {
    @EnvironmentObject var viewModel: ContactsViewModel
    @State private var showContactPicker = false
    @State private var pickedContact: ContactModel?

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.authorizationState {
                case .notDetermined:
                    PermissionRequestView()
                case .denied, .restricted:
                    PermissionDeniedView()
                case .authorized:
                    authorizedContent
                }
            }
            .navigationTitle("ContactLens")
            .toolbar {
                if viewModel.authorizationState == .authorized {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showContactPicker = true
                        } label: {
                            Image(systemName: "person.badge.plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showContactPicker) {
                ContactPickerSheet { contact in
                    pickedContact = contact
                }
            }
            .sheet(item: $pickedContact) { contact in
                ContactDetailView(contact: contact)
            }
        }
    }

    private var authorizedContent: some View {
        VStack(spacing: 0) {
            GroupFilterBar()
                .padding(.horizontal)
                .padding(.vertical, 8)

            if viewModel.isLoading {
                Spacer()
                ProgressView("Loading contacts...")
                Spacer()
            } else if let error = viewModel.errorMessage {
                ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
            } else if viewModel.filteredContacts.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            } else {
                contactList
            }
        }
        .searchable(text: $viewModel.searchText, prompt: "Search contacts")
        .refreshable { await viewModel.loadContacts() }
    }

    private var contactList: some View {
        List(viewModel.filteredContacts) { contact in
            NavigationLink(destination: ContactDetailView(contact: contact)) {
                ContactRowView(contact: contact)
            }
        }
        .listStyle(.plain)
        .animation(.default, value: viewModel.filteredContacts.map(\.id))
    }
}

struct GroupFilterBar: View {
    @EnvironmentObject var viewModel: ContactsViewModel

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(ContactGroup.allCases) { group in
                    FilterChip(group: group, isSelected: viewModel.selectedGroup == group) {
                        viewModel.selectedGroup = group
                    }
                }
            }
        }
    }
}

struct FilterChip: View {
    let group: ContactGroup
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(group.rawValue, systemImage: group.icon)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct ContactRowView: View {
    let contact: ContactModel

    var body: some View {
        HStack(spacing: 12) {
            ContactAvatarView(contact: contact, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(contact.fullName.isEmpty ? "No Name" : contact.fullName)
                    .font(.body)
                    .fontWeight(.medium)
                if !contact.organization.isEmpty {
                    Text(contact.organization)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let phone = contact.primaryPhone {
                    Text(phone)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            CompletenessRing(score: contact.completenessScore / 100)
                .frame(width: 28, height: 28)
        }
        .padding(.vertical, 4)
    }
}

struct ContactAvatarView: View {
    let contact: ContactModel
    let size: CGFloat

    var body: some View {
        Group {
            if let data = contact.imageData, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Circle().fill(avatarColor)
                    Text(contact.initials)
                        .font(.system(size: size * 0.36, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var avatarColor: Color {
        let colors: [Color] = [.blue, .purple, .green, .orange, .red, .teal, .indigo]
        let index = abs(contact.fullName.hashValue) % colors.count
        return colors[index]
    }
}

struct CompletenessRing: View {
    let score: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: 3)
            Circle()
                .trim(from: 0, to: score)
                .stroke(ringColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }

    private var ringColor: Color {
        switch score {
        case 0.8...: return .green
        case 0.6..<0.8: return .blue
        case 0.4..<0.6: return .orange
        default: return .red
        }
    }
}

struct PermissionRequestView: View {
    @EnvironmentObject var viewModel: ContactsViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 72))
                .foregroundStyle(.blue)
            Text("Access Your Contacts")
                .font(.title2)
                .fontWeight(.bold)
            Text("ContactLens analyzes your address book to surface insights about your network — completeness scores, relationship groups, and more.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Button("Allow Access") {
                viewModel.requestAccess()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Spacer()
        }
    }
}

struct PermissionDeniedView: View {
    var body: some View {
        ContentUnavailableView(
            "Contacts Access Denied",
            systemImage: "person.crop.circle.badge.xmark",
            description: Text("Open Settings → ContactLens → Contacts to grant access.")
        )
    }
}

struct ContactPickerSheet: UIViewControllerRepresentable {
    let onPick: (ContactModel) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}

    class Coordinator: NSObject, CNContactPickerDelegate {
        let onPick: (ContactModel) -> Void
        init(onPick: @escaping (ContactModel) -> Void) { self.onPick = onPick }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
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
            guard let full = try? CNContactStore().unifiedContact(withIdentifier: contact.identifier, keysToFetch: keys) else { return }
            DispatchQueue.main.async { self.onPick(ContactModel.from(full)) }
        }
    }
}
