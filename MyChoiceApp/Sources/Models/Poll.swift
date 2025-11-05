//
//  Poll.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import Foundation

struct Poll: Identifiable, Codable, Hashable {
    var id = UUID()
    var ownerId: UUID
    var title: String
    var options: [String]
    var createdAt = Date()
    var isOpen: Bool = true
    var appearance: PollAppearance? = nil
}

struct Ballot: Codable, Hashable {
    let pollId: UUID
    let optionIndex: Int
    let voterId: UUID
}

struct NodeInfo: Codable, Hashable {
    let nodeId: UUID
    let name: String
}

enum WireMessage: Codable {
    case announce(poll: Poll, host: NodeInfo)
    case withdraw(pollId: UUID)
    case cast(ballot: Ballot)
    case close(pollId: UUID)
    case tally(pollId: UUID, counts: [Int], version: Int)
    case stateRequest(known: [UUID: Int])
    case stateSnapshot(poll: Poll, counts: [Int], version: Int)
}

struct Envelope: Codable {
    let id: UUID
    let ttl: Int
    let body: WireMessage
}
