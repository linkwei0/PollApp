//
//  PollCardView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 04.11.2025.
//

import SwiftUI

struct PollCardRow: View {
    @EnvironmentObject var service: PollService
    let poll: Poll
    
    var body: some View {
        contentView
    }
    
    // MARK: - Views
    @ViewBuilder
    private var contentView: some View {
        let theme = poll.appearance?.theme ?? .sunset
        let options = poll.options
        let rawCounts = service.tallies[poll.id] ?? Array(repeating: 0, count: options.count)
        let counts = normalizedCounts(rawCounts, to: options.count)
        let total = counts.reduce(0, +)
        let leader = leaderInfo(options: options, counts: counts)
        
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(theme.gradient)
                    .frame(width: 8)
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(poll.title)
                            .font(.headline)
                            .lineLimit(2)
                        Spacer()
                        if !poll.isOpen {
                            Label("Закрыто", systemImage: "lock.fill")
                                .font(.caption)
                                .padding(.vertical, 4)
                                .padding(.horizontal, 8)
                                .background(.quaternary, in: Capsule())
                        }
                    }
                    
                    if total > 0, let leader = leader {
                        HStack(spacing: 6) {
                            Image(systemName: "crown.fill")
                                .symbolRenderingMode(.hierarchical)
                            Text("\(leader.title) • \(percent(leader.count, of: total))%")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    } else {
                        Text("\(options.count) вариант(а)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    VStack(spacing: 6) {
                        ForEach(options.indices.prefix(3), id: \.self) { i in
                            MiniBarRow(
                                title: options[i],
                                value: counts[i],
                                total: total,
                                theme: theme
                            )
                        }
                    }
                    
                    HStack(spacing: 8) {
                        Label(timeAgoString(since: poll.createdAt), systemImage: "clock")
                        Spacer()
                        Label("\(total)", systemImage: "person.3.fill")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
                .padding(.trailing, 12)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Private methods
    private func leaderInfo(options: [String], counts: [Int]) -> (title: String, count: Int)? {
        guard let idx = counts.enumerated().max(by: { $0.element < $1.element })?.offset,
              counts[idx] > 0 else { return nil }
        return (options[idx], counts[idx])
    }
    
    private func normalizedCounts(_ counts: [Int], to count: Int) -> [Int] {
        if counts.count == count { return counts }
        if counts.count > count { return Array(counts.prefix(count)) }
        return counts + Array(repeating: 0, count: count - counts.count)
    }
    
    private func timeAgoString(since date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "RU_ru")
        return f.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - MiniBarRow
private struct MiniBarRow: View {
    let title: String
    let value: Int
    let total: Int
    let theme: ThemeName
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).lineLimit(1)
                Spacer()
                Text(total > 0 ? "\(value) • \(percent(value, of: total))%" : "\(value)")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
            GeometryReader { geo in
                let w = geo.size.width
                let fill = total > 0 ? CGFloat(value) / CGFloat(total) : 0
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.15))
                    Capsule()
                        .fill(theme.gradient)
                        .frame(width: max(6, w * fill))
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - Helpers
private func percent(_ part: Int, of total: Int) -> Int {
    guard total > 0 else { return 0 }
    return Int(round((Double(part) / Double(total)) * 100.0))
}
