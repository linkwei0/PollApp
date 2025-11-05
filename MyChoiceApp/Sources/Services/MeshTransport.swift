//
//  MeshHub.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import Foundation
import MultipeerConnectivity
import UIKit

final class MeshTransport: NSObject, Transport {
    let id: TransportID = .mesh
    var onEnvelope: ((Envelope, TransportID) -> Void)?
    var onEvent: ((TransportID, TransportEvent) -> Void)?
    
    private let serviceType = "votemeshdemo"
    private let me: MCPeerID = MeshTransport.persistentPeerID()
    
    // MPC-состав
    private lazy var session = MCSession(peer: me, securityIdentity: nil, encryptionPreference: .required)
    private lazy var advertiser = MCNearbyServiceAdvertiser(peer: me, discoveryInfo: nil, serviceType: serviceType)
    private lazy var browser = MCNearbyServiceBrowser(peer: me, serviceType: serviceType)
    
    private var excludePeerForEnvelope: [UUID: MCPeerID] = [:]
    
    private var lastSentAt = Date.distantPast
    private let minInterval: TimeInterval = 0.0
    
    override init() {
        super.init()
        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self
    }
    
    func start() {
        advertiser.startAdvertisingPeer()
        browser.startBrowsingForPeers()
        onEvent?(id, .ready)
    }
    
    func stop() {
        advertiser.stopAdvertisingPeer()
        browser.stopBrowsingForPeers()
        session.disconnect()
    }
    
    func send(_ env: Envelope) {
        guard env.ttl > 0 else { return }
        guard let data = try? JSONEncoder().encode(env) else { return }
        var peers = session.connectedPeers
        if let ex = excludePeerForEnvelope[env.id] {
            peers.removeAll { $0 == ex }
            excludePeerForEnvelope[env.id] = nil
        }
        guard !peers.isEmpty else { return }
        let delta = Date().timeIntervalSince(lastSentAt)
        let wait = max(0, minInterval - delta)
        DispatchQueue.global().asyncAfter(deadline: .now() + wait) {
            try? self.session.send(data, toPeers: peers, with: .reliable)
            self.lastSentAt = Date()
        }
    }
    
    private static func persistentPeerID() -> MCPeerID {
        let key = "mpc.peerid.v1"
        if let data = UserDefaults.standard.data(forKey: key),
           let peer = try? NSKeyedUnarchiver.unarchivedObject(ofClass: MCPeerID.self, from: data) {
            return peer
        }
        let peer = MCPeerID(displayName: UIDevice.current.name)
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: peer, requiringSecureCoding: true) {
            UserDefaults.standard.set(data, forKey: key)
        }
        return peer
    }
}

// MARK: - Advertiser/Browser
extension MeshTransport: MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, MCSessionDelegate {
    func browser(_ b: MCNearbyServiceBrowser, foundPeer p: MCPeerID, withDiscoveryInfo: [String : String]?) {
        if me.displayName < p.displayName {
            b.invitePeer(p, to: session, withContext: nil, timeout: 10)
        }
    }
    
    func browser(_ b: MCNearbyServiceBrowser, lostPeer p: MCPeerID) {}
    
    func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer p: MCPeerID,
                    withContext c: Data?, invitationHandler h: @escaping (Bool, MCSession?) -> Void) {
        h(true, session)
    }
    
    func session(_ s: MCSession, peer p: MCPeerID, didChange state: MCSessionState) {
        if state == .connected { onEvent?(id, .peerConnected) }
    }
    
    func session(_ s: MCSession, didReceive data: Data, fromPeer p: MCPeerID) {
        guard let env = try? JSONDecoder().decode(Envelope.self, from: data) else { return }
        excludePeerForEnvelope[env.id] = p
        onEnvelope?(env, id)
    }
    
    func session(_ session: MCSession, didReceiveCertificate certificate: [Any]?, fromPeer peerID: MCPeerID,
                 certificateHandler: @escaping (Bool) -> Void) {
        certificateHandler(true)
    }
    
    func session(_ s: MCSession, didReceive stream: InputStream, withName: String, fromPeer: MCPeerID) {}
    func session(_ s: MCSession, didStartReceivingResourceWithName: String, fromPeer: MCPeerID, with: Progress) {}
    func session(_ s: MCSession, didFinishReceivingResourceWithName: String, fromPeer: MCPeerID, at: URL?, withError: Error?) {}
}
