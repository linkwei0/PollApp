//
//  PollRoomView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import SwiftUI
import UIKit

struct PollDetailsView: View {
    @EnvironmentObject var service: PollService
    
    @State private var showCamera = false
    @State private var cameraSession: HandsUpSnapshotSession?
    @State private var chooseOptionForCamera = false
    @State private var optionForCamera: Int? = nil
    @State private var showConfirm = false
    @State private var pendingCount = 0
    @State private var pendingOptionIdx = 0
    @State private var myChoice: Int? = nil
    
    private let pollId: UUID
    
    init(poll: Poll) {
        self.pollId = poll.id
    }
    
    init(pollId: UUID) {
        self.pollId = pollId
    }
    
    var body: some View {
        contentView
            .fullScreenCover(isPresented: $showCamera) {
                if let session = cameraSession {
                    CameraSnapshotView(session: session) {
                        showCamera = false
                        cameraSession = nil
                    }
                }
            }
            .sheet(isPresented: $showConfirm) {
                ConfirmAddVotesSheet(
                    poll: service.poll(by: pollId),
                    count: $pendingCount,
                    optionIndex: $pendingOptionIdx,
                    onConfirm: {
                        guard pendingCount > 0 else {
                            showConfirm = false
                            return
                        }
                        service.castBulkFromCamera(
                            pollId: pollId,
                            optionIndex: pendingOptionIdx,
                            count: pendingCount
                        )
                        showConfirm = false
                    },
                    onRetake: {
                        showConfirm = false
                        startSnap()
                    },
                    onCancel: { showConfirm = false }
                )
                .presentationDetents([.height(270), .medium])
            }
            .onAppear {
                myChoice = UserDefaults.standard.object(forKey: "myvote-\(pollId.uuidString)") as? Int
            }
    }
    
    // MARK: - Views
    @ViewBuilder
    private var contentView: some View {
        if let poll = service.poll(by: pollId) {
            let theme = poll.appearance?.theme ?? .sunset
            let visual = poll.appearance?.visual ?? .bigButtons
            let options = poll.options
            let rawCounts = service.tallies[pollId] ?? Array(repeating: 0, count: options.count)
            let counts = normalizedCounts(rawCounts, to: options.count)
            let total = counts.reduce(0, +)
            let hasVoted = service.hasVoted(pollId: pollId)
            let isOpen = poll.isOpen
            
            ScrollView {
                VStack(spacing: 16) {
                    header(poll: poll, theme: theme, total: total)
                    
                    Group {
                        switch visual {
                        case .bigButtons:
                            bigButtons(options: options,
                                       counts: counts,
                                       theme: theme,
                                       isOpen: isOpen,
                                       hasVoted: hasVoted)
                        case .bars:
                            bars(options: options,
                                 counts: counts,
                                 theme: theme,
                                 isOpen: isOpen,
                                 hasVoted: hasVoted)
                        case .emoji:
                            emoji(options: options,
                                  counts: counts,
                                  emojis: poll.appearance?.emojis,
                                  theme: theme,
                                  isOpen: isOpen,
                                  hasVoted: hasVoted)
                        }
                    }
                    .animation(.spring(response: 0.35, dampingFraction: 0.9), value: counts)
                    .padding(.horizontal, 16)
                    
                    footerActions(isOpen: isOpen, theme: theme)
                }
                .padding(.bottom, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if service.poll(by: pollId)?.isOpen == true {
                    Button {
                        if optionForCamera == nil {
                            chooseOptionForCamera = true
                        } else {
                            startSnap()
                        }
                    } label: {
                        Image(systemName: "camera")
                    }
                }
            }
            .confirmationDialog("Для какой опции считать руки?",
                                isPresented: $chooseOptionForCamera, titleVisibility: .visible) {
                if let poll = service.poll(by: pollId) {
                    ForEach(poll.options.indices, id: \.self) { i in
                        Button(poll.options[i]) {
                            optionForCamera = i
                            startSnap()
                        }
                    }
                }
                Button("Отмена", role: .cancel) {}
            }
        } else {
            ContentUnavailableView("Опрос недоступен",
                                   systemImage: "exclamationmark.triangle",
                                   description: Text("Похоже, хост закрыл или удалил опрос."))
            .padding()
        }
    }
    
    @ViewBuilder
    private func header(poll: Poll, theme: ThemeName, total: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(theme.gradient)
            VStack(spacing: 8) {
                Text(poll.title)
                    .font(.title3).bold()
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Image(systemName: "person.3.fill")
                        .foregroundStyle(.white.opacity(0.9))
                    Text("\(total) проголосовали")
                        .foregroundStyle(.white.opacity(0.9))
                        .font(.subheadline)
                }
            }
            .padding(16)
        }
        .frame(height: 120)
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private func bigButtons(
        options: [String],
        counts: [Int],
        theme: ThemeName,
        isOpen: Bool,
        hasVoted: Bool
    ) -> some View {
        VStack(spacing: 10) {
            ForEach(options.indices, id: \.self) { i in
                Button {
                    vote(i)
                } label: {
                    HStack {
                        Text(options[i])
                            .bold()
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Text("\(counts[i])")
                            .foregroundStyle(.white.opacity(0.95))
                            .font(.subheadline)
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(myChoice == i ? theme.gradient.opacity(1.0) : theme.gradient.opacity(0.55))
                    )
                }
                .buttonStyle(.plain)
                .disabled(hasVoted || !isOpen)
            }
            
            if hasVoted {
                Label("Ваш голос учтён", systemImage: "checkmark.seal.fill")
                    .font(.footnote)
                    .foregroundStyle(.green)
                    .padding(.top, 4)
            } else if !isOpen {
                Text("Голосование закрыто").font(.footnote).foregroundStyle(.green)
            }
        }
    }
    
    @ViewBuilder
    private func bars(
        options: [String],
        counts: [Int],
        theme: ThemeName,
        isOpen: Bool,
        hasVoted: Bool
    ) -> some View {
        VStack(spacing: 10) {
            let total = max(counts.reduce(0,+), 1)
            ForEach(options.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(options[i])
                            .lineLimit(2)
                        Spacer()
                        Text("\(percent(counts[i], of: total))% · \(counts[i])")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    GeometryReader { geo in
                        let w = geo.size.width
                        let fill = CGFloat(counts[i]) / CGFloat(total)
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.secondary.opacity(0.15))
                            Capsule()
                                .fill(theme.gradient)
                                .frame(width: max(8, w * fill))
                        }
                    }
                    .frame(height: 10)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.secondarySystemBackground))
                )
                .onTapGesture {
                    vote(i)
                }
                .opacity((hasVoted || !isOpen) ? 0.95 : 1)
            }
            
            statusFooter(isOpen: isOpen, hasVoted: hasVoted)
        }
    }
    
    @ViewBuilder
    private func emoji(
        options: [String],
        counts: [Int],
        emojis: [String]?,
        theme: ThemeName,
        isOpen: Bool,
        hasVoted: Bool
    ) -> some View {
        VStack(spacing: 12) {
            let emojiSet: [String] = {
                if let e = emojis, e.count == options.count { return e }
                return options.map { String($0.prefix(2)).trimmingCharacters(in: .whitespaces) }
            }()
            
            HStack(spacing: 18) {
                ForEach(options.indices, id: \.self) { i in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color(.secondarySystemBackground))
                                .overlay(
                                    Circle()
                                        .strokeBorder(theme == .graphite ? Color.white.opacity(0.15) : Color.black.opacity(0.05))
                                )
                                .frame(width: 52, height: 52)
                            
                            Text(emojiSet[i])
                                .font(.title)
                        }
                        Text("\(counts[i])")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .overlay(alignment: .topTrailing) {
                        if myChoice == i {
                            Image(systemName: "checkmark.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.green)
                                .offset(x: 6, y: -6)
                        }
                    }
                    .onTapGesture {
                        vote(i)
                    }
                    .opacity((hasVoted || !isOpen) ? 0.95 : 1.0)
                }
            }
            statusFooter(isOpen: isOpen, hasVoted: hasVoted)
        }
    }
    
    @ViewBuilder
    private func footerActions(isOpen: Bool, theme: ThemeName) -> some View {
        HStack {
            if isOpen {
                if service.isOwner(for: pollId) {
                    Button {
                        service.close(pollId: pollId)
                    } label: {
                        Label("Закрыть голосование", systemImage: "lock.fill")
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                Label("Голосование закрыто", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(height: 48)
            }
        }
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private func statusFooter(isOpen: Bool, hasVoted: Bool) -> some View {
        if hasVoted {
            Label("Ваш голос учтён", systemImage: "checkmark.seal.fill")
                .font(.footnote)
                .foregroundStyle(.green)
        } else if !isOpen {
            Text("Голосование закрыто").font(.footnote).foregroundStyle(.green)
        } else {
            Text("Нажмите, чтобы проголосовать")
                .font(.footnote)
                .foregroundStyle(.green)
        }
    }
    
    // MARK: - Actions
    private func vote(_ index: Int) {
        guard let poll = service.poll(by: pollId),
              poll.isOpen,
              !service.hasVoted(pollId: pollId)
        else { return }
        
        service.cast(pollId: pollId, option: index)
        
        myChoice = index
        UserDefaults.standard.set(index, forKey: "myvote-\(pollId.uuidString)")
    }
    
    private func startSnap() {
        guard let idx = optionForCamera else { return }
        let s = HandsUpSnapshotSession()
        s.onResult = { count in
            optionForCamera = nil
            showCamera = false
            cameraSession = nil
            pendingCount = max(0, count)
            pendingOptionIdx = idx
            showConfirm = true
        }
        s.onError = { _ in
            showCamera = false
            cameraSession = nil
            optionForCamera = nil
        }
        cameraSession = s
        showCamera = true
    }
    
    // MARK: - Private methods
    private func percent(_ part: Int, of total: Int) -> Int {
        guard total > 0 else { return 0 }
        return Int(round((Double(part) / Double(total)) * 100.0))
    }
    
    private func normalizedCounts(_ counts: [Int], to count: Int) -> [Int] {
        if counts.count == count { return counts }
        if counts.count > count { return Array(counts.prefix(count)) }
        return counts + Array(repeating: 0, count: count - counts.count)
    }
}
