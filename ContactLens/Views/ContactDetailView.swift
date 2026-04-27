import SwiftUI
import Contacts
import ContactsUI

struct ContactDetailView: View {
    let contact: ContactModel
    @StateObject private var viewModel: ContactDetailViewModel
    @State private var showNativeCard = false

    init(contact: ContactModel) {
        self.contact = contact
        _viewModel = StateObject(wrappedValue: ContactDetailViewModel(contact: contact))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                completenessSection
                if !contact.phoneNumbers.isEmpty { contactInfoSection(title: "Phone", items: contact.phoneNumbers, icon: "phone.fill", color: .green) }
                if !contact.emailAddresses.isEmpty { contactInfoSection(title: "Email", items: contact.emailAddresses, icon: "envelope.fill", color: .orange) }
                if !contact.postalAddresses.isEmpty { addressSection }
                if let birthday = viewModel.birthdayString { birthdaySection(birthday) }
                if !contact.socialProfiles.isEmpty { contactInfoSection(title: "Social", items: contact.socialProfiles, icon: "at", color: .blue) }
                if !contact.note.isEmpty { noteSection }
                viewInContactsButton
            }
            .padding()
        }
        .navigationTitle(contact.fullName.isEmpty ? "No Name" : contact.fullName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showNativeCard) {
            CNContactViewSheet(contactIdentifier: contact.id)
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            ContactAvatarView(contact: contact, size: 90)
            VStack(spacing: 4) {
                Text(contact.fullName.isEmpty ? "No Name" : contact.fullName)
                    .font(.title2)
                    .fontWeight(.bold)
                if !contact.jobTitle.isEmpty || !contact.organization.isEmpty {
                    Text([contact.jobTitle, contact.organization].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 16) {
                if let phone = contact.primaryPhone {
                    Link(destination: URL(string: "tel:\(phone.filter { $0.isNumber })")!) {
                        QuickActionButton(icon: "phone.fill", label: "Call", color: .green)
                    }
                }
                if let email = contact.primaryEmail {
                    Link(destination: URL(string: "mailto:\(email)")!) {
                        QuickActionButton(icon: "envelope.fill", label: "Email", color: .blue)
                    }
                }
                if let phone = contact.primaryPhone {
                    Link(destination: URL(string: "sms:\(phone.filter { $0.isNumber })")!) {
                        QuickActionButton(icon: "message.fill", label: "Message", color: .teal)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var completenessSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Profile Completeness")
                    .font(.headline)
                Text(viewModel.completenessLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: contact.completenessScore / 100)
                    .stroke(Color(viewModel.completenessColor), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(contact.completenessScore))%")
                    .font(.caption)
                    .fontWeight(.bold)
            }
            .frame(width: 60, height: 60)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func contactInfoSection(title: String, items: [LabeledValue], icon: String, color: Color) -> some View {
        DetailCard(title: title, icon: icon, color: color) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(items) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.label.isEmpty ? title : item.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(item.value)
                                .font(.subheadline)
                        }
                        Spacer()
                    }
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    private var addressSection: some View {
        DetailCard(title: "Address", icon: "mappin.and.ellipse", color: .red) {
            ForEach(contact.postalAddresses) { addr in
                VStack(alignment: .leading, spacing: 2) {
                    if !addr.label.isEmpty {
                        Text(addr.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if !addr.street.isEmpty { Text(addr.street).font(.subheadline) }
                    let cityState = [addr.city, addr.state].filter { !$0.isEmpty }.joined(separator: ", ")
                    if !cityState.isEmpty { Text(cityState).font(.subheadline) }
                    if !addr.country.isEmpty { Text(addr.country).font(.subheadline).foregroundStyle(.secondary) }
                }
            }
        }
    }

    private func birthdaySection(_ birthday: String) -> some View {
        DetailCard(title: "Birthday", icon: "gift.fill", color: .pink) {
            HStack {
                Text(birthday)
                    .font(.subheadline)
                Spacer()
                if viewModel.upcomingBirthday {
                    Text("Coming up!")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.pink.opacity(0.15))
                        .foregroundStyle(.pink)
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var noteSection: some View {
        DetailCard(title: "Note", icon: "note.text", color: .yellow) {
            Text(contact.note)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var viewInContactsButton: some View {
        Button {
            showNativeCard = true
        } label: {
            Label("View in Contacts", systemImage: "person.crop.circle")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

struct QuickActionButton: View {
    let icon: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(color.opacity(0.15))
                    .frame(width: 52, height: 52)
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

struct DetailCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(color)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct CNContactViewSheet: UIViewControllerRepresentable {
    let contactIdentifier: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> UINavigationController {
        let store = CNContactStore()
        let keys = CNContactViewController.descriptorForRequiredKeys()
        guard let contact = try? store.unifiedContact(withIdentifier: contactIdentifier, keysToFetch: [keys]) else {
            return UINavigationController()
        }
        let vc = CNContactViewController(for: contact)
        vc.allowsEditing = false
        vc.allowsActions = true
        let nav = UINavigationController(rootViewController: vc)
        vc.navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: context.coordinator,
            action: #selector(Coordinator.dismiss)
        )
        return nav
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}

    class Coordinator: NSObject {
        @objc func dismiss() {}
    }
}
