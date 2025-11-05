//
//  Transport.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import Foundation

enum TransportID { case mesh }

protocol Transport: AnyObject {
    var id: TransportID { get }
    var onEnvelope: ((Envelope, TransportID) -> Void)? { get set }
    var onEvent: ((TransportID, TransportEvent) -> Void)? { get set }
    func send(_ env: Envelope)
    func start()
    func stop()
}

enum TransportEvent {
    case ready
    case peerConnected
}

final class LRUSet<Element: Hashable> {
    private var dict: [Element: Date] = [:]
    private var order: [Element] = []
    private let capacity: Int
    private let ttl: TimeInterval?
    
    init(capacity: Int = 50_000, ttl: TimeInterval? = 300) {
        self.capacity = capacity
        self.ttl = ttl
    }
    
    func insert(_ e: Element) -> Bool {
        prune()
        
        if dict[e] != nil {
            return false
        }
        
        dict[e] = Date()
        order.append(e)
        
        if order.count > capacity {
            let oldest = order.removeFirst()
            dict.removeValue(forKey: oldest)
        }
        
        return true
    }
    
    private func prune() {
        guard let ttl else { return }
        
        let now = Date()
        while let first = order.first, let ts = dict[first], now.timeIntervalSince(ts) > ttl {
            _ = order.removeFirst()
            dict.removeValue(forKey: first)
        }
    }
}
