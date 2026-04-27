import SwiftUI

struct InsightsDashboardView: View {
    @EnvironmentObject var viewModel: ContactsViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.authorizationState == .authorized {
                        insightsGrid
                        if !viewModel.organizationBreakdown.isEmpty {
                            breakdownSection(
                                title: "Top Organizations",
                                icon: "building.2.fill",
                                color: .blue,
                                items: viewModel.organizationBreakdown.map { ($0.org, $0.count) }
                            )
                        }
                        if !viewModel.cityBreakdown.isEmpty {
                            breakdownSection(
                                title: "Top Cities",
                                icon: "map.fill",
                                color: .green,
                                items: viewModel.cityBreakdown.map { ($0.city, $0.count) }
                            )
                        }
                        completenessDistribution
                    } else {
                        ContentUnavailableView(
                            "No Data Yet",
                            systemImage: "chart.bar.xaxis",
                            description: Text("Grant access to contacts to see your network insights.")
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Insights")
        }
    }

    private var insightsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(viewModel.insights) { insight in
                InsightCard(insight: insight)
            }
        }
    }

    private func breakdownSection(title: String, icon: String, color: Color, items: [(String, Int)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)
            let maxVal = items.first?.1 ?? 1
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 10) {
                    Text(item.0)
                        .font(.subheadline)
                        .lineLimit(1)
                        .frame(width: 110, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color.opacity(0.2))
                            .overlay(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(color)
                                    .frame(width: geo.size.width * CGFloat(item.1) / CGFloat(maxVal))
                            }
                    }
                    .frame(height: 16)
                    Text("\(item.1)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .frame(width: 28, alignment: .trailing)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var completenessDistribution: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Completeness Distribution", systemImage: "chart.pie.fill")
                .font(.headline)
                .foregroundStyle(.purple)
            let total = Double(viewModel.contacts.count)
            let buckets: [(label: String, count: Int, color: Color)] = [
                ("Excellent (80%+)", viewModel.contacts.filter { $0.completenessScore >= 80 }.count, .green),
                ("Good (60–79%)", viewModel.contacts.filter { $0.completenessScore >= 60 && $0.completenessScore < 80 }.count, .blue),
                ("Fair (40–59%)", viewModel.contacts.filter { $0.completenessScore >= 40 && $0.completenessScore < 60 }.count, .orange),
                ("Incomplete (<40%)", viewModel.contacts.filter { $0.completenessScore < 40 }.count, .red)
            ]
            ForEach(buckets, id: \.label) { bucket in
                HStack(spacing: 10) {
                    Circle().fill(bucket.color).frame(width: 10, height: 10)
                    Text(bucket.label)
                        .font(.caption)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(bucket.count)")
                        .font(.caption)
                        .fontWeight(.semibold)
                    if total > 0 {
                        Text(String(format: "%.0f%%", Double(bucket.count) / total * 100))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 36, alignment: .trailing)
                    }
                }
                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(bucket.color.opacity(0.15))
                        .overlay(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(bucket.color)
                                .frame(width: total > 0 ? geo.size.width * CGFloat(bucket.count) / CGFloat(total) : 0)
                        }
                }
                .frame(height: 12)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct InsightCard: View {
    let insight: ContactInsight

    private var cardColor: Color {
        switch insight.color {
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        case "yellow": return .yellow
        default: return .accentColor
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: insight.icon)
                .font(.title2)
                .foregroundStyle(cardColor)
            Text(insight.value)
                .font(.title3)
                .fontWeight(.bold)
            Text(insight.title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(cardColor.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
