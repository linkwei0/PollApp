//
//  VoteService.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import UIKit
import Combine

@MainActor
final class PollService: ObservableObject {
    // MARK: - Properties
    @Published private(set) var openPolls: [Poll] = []
    @Published private(set) var tallies: [UUID: [Int]] = [:]
    
    private var versions: [UUID: Int] = [:]
    private var votersByPoll: [UUID: Set<UUID>] = [:]
    
    private let hub: MultiTransport
    private let me: NodeInfo
    
    // MARK: - Init
    init(hub: MultiTransport) {
        self.hub = hub
        self.me = NodeInfo(nodeId: Identity.shared.userId, name: Identity.shared.name)
        self.hub.onMessage = { [weak self] msg in
            Task { @MainActor in
                self?.handle(msg)
            }
        }
        self.hub.onEvent = { [weak self] _, ev in
            if case .ready = ev { self?.requestStateSync() }
            if case .peerConnected = ev { self?.requestStateSync() }
        }
        restoreFromDisk()
    }
    
    // MARK: - Public methods
    func createPoll(title: String, options: [String], appearance: PollAppearance? = nil) {
        let userId = Identity.shared.userId
        let poll = Poll(
            ownerId: userId,
            title: title,
            options: options,
            appearance: appearance
        )
        openPolls.append(poll)
        tallies[poll.id] = Array(repeating: 0, count: options.count)
        versions[poll.id] = 0
        votersByPoll[poll.id] = []
        hub.broadcast(.announce(poll: poll, host: me))
        persistToDisk()
    }
    
    func cast(pollId: UUID, option index: Int) {
        guard
            let pollIdx = openPolls.firstIndex(where: { $0.id == pollId }),
            openPolls[pollIdx].isOpen,
            var counts = tallies[pollId],
            counts.indices.contains(index),
            votersByPoll[pollId]?.contains(me.nodeId) != true
        else { return }
        
        votersByPoll[pollId, default: []].insert(me.nodeId)
        counts[index] += 1
        tallies[pollId] = counts
        versions[pollId, default: 0] += 1
        
        let ballot = Ballot(pollId: pollId, optionIndex: index, voterId: me.nodeId)
        hub.broadcast(.cast(ballot: ballot))
        publishTally(for: pollId)
        persistToDisk()
    }
    
    func close(pollId: UUID) {
        if let i = openPolls.firstIndex(where: { $0.id == pollId }) {
            openPolls[i].isOpen = false
            versions[pollId, default: 0] += 1
            hub.broadcast(.close(pollId: pollId))
            publishTally(for: pollId)
            persistToDisk()
        }
    }
    
    func hasVoted(pollId: UUID) -> Bool {
        votersByPoll[pollId]?.contains(me.nodeId) == true
    }

    func poll(by id: UUID) -> Poll? {
        openPolls.first(where: { $0.id == id })
    }
    
    func isOwner(for pollId: UUID) -> Bool {
        guard let poll = poll(by: pollId) else { return false }
        let userId = Identity.shared.userId
        return poll.ownerId == userId
    }
    
    // MARK: - Private methods
    private func publishTally(for pollId: UUID) {
        if let counts = tallies[pollId], let v = versions[pollId] {
            hub.broadcast(.tally(pollId: pollId, counts: counts, version: v))
        }
    }
    
    private func requestStateSync() {
        hub.broadcast(.stateRequest(known: versions))
    }
    
    private func handle(_ msg: WireMessage) {
        switch msg {
        case let .announce(poll, _):
            if !openPolls.contains(where: { $0.id == poll.id }) {
                openPolls.append(poll)
                tallies[poll.id] = Array(repeating: 0, count: poll.options.count)
                versions[poll.id] = 0
                votersByPoll[poll.id] = []
                persistToDisk()
            }

        case let .withdraw(pollId):
            openPolls.removeAll { $0.id == pollId }
            tallies[pollId] = nil
            versions[pollId] = nil
            votersByPoll[pollId] = nil
            persistToDisk()

        case let .cast(ballot):
            Task { @MainActor in
                apply(ballot: ballot)
            }

        case let .tally(pollId, counts, version):
            if version > (versions[pollId] ?? -1) {
                tallies[pollId] = counts
                versions[pollId] = version
                persistToDisk()
            }

        case let .close(pollId):
            if let i = openPolls.firstIndex(where: { $0.id == pollId }) {
                openPolls[i].isOpen = false
                versions[pollId, default: 0] += 1
                persistToDisk()
            }

        case let .stateRequest(known):
            for poll in openPolls {
                let localV = versions[poll.id] ?? 0
                let remoteV = known[poll.id] ?? -1
                if localV > remoteV, let counts = tallies[poll.id] {
                    hub.broadcast(.stateSnapshot(poll: poll, counts: counts, version: localV))
                }
            }

        case let .stateSnapshot(poll, counts, version):
            if let idx = openPolls.firstIndex(where: { $0.id == poll.id }) {
                if version > (versions[poll.id] ?? -1) {
                    openPolls[idx].isOpen = poll.isOpen
                    tallies[poll.id] = counts
                    versions[poll.id] = version
                    persistToDisk()
                }
            } else {
                openPolls.append(poll)
                tallies[poll.id] = counts
                versions[poll.id] = version
                votersByPoll[poll.id] = []
                persistToDisk()
            }
        }
    }

    private func apply(ballot: Ballot) {
        guard votersByPoll[ballot.pollId]?.contains(ballot.voterId) != true else { return }
        guard
            var counts = tallies[ballot.pollId],
            counts.indices.contains(ballot.optionIndex),
            let pollIdx = openPolls.firstIndex(where: { $0.id == ballot.pollId }),
            openPolls[pollIdx].isOpen
        else { return }

        votersByPoll[ballot.pollId, default: []].insert(ballot.voterId)
        counts[ballot.optionIndex] += 1
        tallies[ballot.pollId] = counts
        versions[ballot.pollId, default: 0] += 1
        persistToDisk()
    }
    
    private struct SnapshotOnDisk: Codable {
        let polls: [Poll]
        let tallies: [UUID: [Int]]
        let versions: [UUID: Int]
        let votersByPoll: [UUID: Set<UUID>]
    }

    private func persistToDisk() {
        let snap = SnapshotOnDisk(
            polls: openPolls,
            tallies: tallies,
            versions: versions,
            votersByPoll: votersByPoll
        )
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: "mesh.snapshot")
        }
    }

    private func restoreFromDisk() {
        guard let data = UserDefaults.standard.data(forKey: "mesh.snapshot"),
              let snap = try? JSONDecoder().decode(SnapshotOnDisk.self, from: data) else { return }
        openPolls = snap.polls
        tallies = snap.tallies
        versions = snap.versions
        votersByPoll = snap.votersByPoll
    }
}

// MARK: - SmartCamera
extension PollService {
    func castBulkFromCamera(pollId: UUID, optionIndex: Int, count: Int) {
        guard count > 0 else { return }
        for _ in 0..<count {
            let voter = UUID()
            let ballot = Ballot(pollId: pollId, optionIndex: optionIndex, voterId: voter)
            
            Task { @MainActor in
                self.handle(.cast(ballot: ballot))
                self.hub.broadcast(.cast(ballot: ballot))
            }
        }
        
        Task { @MainActor in
            if let counts = self.tallies[pollId], let v = self.versions[pollId] {
                self.hub.broadcast(.tally(pollId: pollId, counts: counts, version: v))
            }
        }
    }
}
