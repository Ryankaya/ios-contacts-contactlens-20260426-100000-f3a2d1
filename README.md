# ContactLens

A production-quality iOS app demonstrating **Contacts** and **ContactsUI** frameworks via a smart contact relationship analyzer and network insights dashboard.

## Feature Overview

**Contacts framework** (`CNContactStore`, `CNContact`, `CNContactFetchRequest`) combined with **ContactsUI** (`CNContactPickerViewController`, `CNContactViewController`) to deliver:

- Full address book ingestion with streaming `enumerateContacts` for memory efficiency
- Native contact picker sheet via `CNContactPickerViewController`
- Native contact card view via `CNContactViewController`
- Permission flow with graceful degradation
- Smart filtering: by photo, birthday, completeness score, organization
- Real-time search across name, phone, email, and organization fields
- Profile completeness scoring (photo, phone, email, organization, birthday)

## Insights Dashboard

- Total contacts, phone/email/photo/birthday coverage stats
- Top organizations bar chart
- Top cities bar chart
- Completeness distribution breakdown

## Architecture (MVVM)

```
ContactLens/
├── Models/
│   └── ContactModel.swift        # Value-type wrappers around CNContact data
├── ViewModels/
│   ├── ContactsViewModel.swift   # @MainActor, ObservableObject, async contact loading
│   └── ContactDetailViewModel.swift
└── Views/
    ├── ContentView.swift
    ├── ContactListView.swift     # List + CNContactPickerViewController
    ├── ContactDetailView.swift   # Detail + CNContactViewController sheet
    └── InsightsDashboardView.swift
```

## Requirements

- iOS 16.2+
- Xcode 15+
- Physical device or simulator with contacts populated

## Apple Documentation

- [Contacts framework](https://developer.apple.com/documentation/contacts)
- [ContactsUI framework](https://developer.apple.com/documentation/contactsui)
- [CNContactStore](https://developer.apple.com/documentation/contacts/cncontactstore)
- [CNContactPickerViewController](https://developer.apple.com/documentation/contactsui/cncontactpickerviewcontroller)
