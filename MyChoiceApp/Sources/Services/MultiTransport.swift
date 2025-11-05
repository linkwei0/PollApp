//
//  MultiTransport.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import Foundation

final class MultiTransport {
    // MARK: - Properties
    var onMessage: ((WireMessage) -> Void)?
    
    var onEvent: ((TransportID, TransportEvent) -> Void)? {
        didSet {
            transports.forEach { t in
                t.onEvent = { [weak self] id, ev in self?.onEvent?(id, ev) }
            }
        }
    }
    
    private let transports: [Transport]
    private let seen = LRUSet<UUID>(capacity: 50_000, ttl: 300)
    
    // MARK: - Init
    init(_ transports: [Transport]) {
        self.transports = transports
        for t in transports {
            t.onEnvelope = { [weak self] env, from in
                self?.ingest(env, from: from)
            }
        }
    }
    
    // MARK: - Public methods
    func start() {
        transports.forEach { $0.start() }
    }
    
    func stop()  {
        transports.forEach { $0.stop() }
    }
    
    func broadcast(_ msg: WireMessage, ttl: Int = 3) {
        let env = Envelope(id: UUID(), ttl: ttl, body: msg)
        ingest(env, from: nil)
    }
    
    // MARK: - Private methods
    private func ingest(_ env: Envelope, from: TransportID?) {
        guard env.ttl > 0, seen.insert(env.id) else { return }
        onMessage?(env.body)
        
        let next = Envelope(id: env.id, ttl: env.ttl - 1, body: env.body)
        
        for t in transports {
            t.send(next)
        }
    }
}
