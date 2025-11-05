//
//  DiscoverView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import SwiftUI

struct PollListView: View {
    @EnvironmentObject var service: PollService
    @State private var showCreate = false
    @State private var searchText = ""

    private var currentPolls: [Poll] {
        service.openPolls
            .filter { $0.isOpen && matchSearch($0) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private var pastPolls: [Poll] {
        service.openPolls
            .filter { !$0.isOpen && matchSearch($0) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            contentView
        }
    }
    
    // MARK: - Views
    private var contentView: some View {
        Group {
            if currentPolls.isEmpty && pastPolls.isEmpty {
                ContentUnavailableView(
                    "Нет голосований рядом",
                    systemImage: "person.3.sequence.fill",
                    description: Text("Создайте первое голосование — участники поблизости увидят его автоматически.")
                )
                .toolbar {
                    createButton
                }
            } else {
                List {
                    if !currentPolls.isEmpty {
                        Section {
                            ForEach(currentPolls) { poll in
                                NavigationLink {
                                    PollDetailsView(poll: poll)
                                } label: {
                                    PollCardRow(poll: poll)
                                }
                                .listRowSeparator(.hidden)
                            }
                        } header: {
                            sectionHeader(title: "Текущие")
                        }
                        .listRowBackground(Color.clear)
                    }

                    if !pastPolls.isEmpty {
                        Section {
                            ForEach(pastPolls) { poll in
                                NavigationLink {
                                    PollDetailsView(poll: poll)
                                } label: {
                                    PollCardRow(poll: poll)
                                }
                                .listRowSeparator(.hidden)
                            }
                        } header: {
                            sectionHeader(title: "Прошедшие")
                        }
                        .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .toolbar { createButton }
            }
        }
        .navigationTitle("Голосования рядом")
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Поиск по названию")
        .sheet(isPresented: $showCreate) {
            CreatePollView().environmentObject(service)
        }
    }
    
    @ToolbarContentBuilder
    private var createButton: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showCreate = true
            } label: {
                Label("Создать", systemImage: "plus.circle.fill")
            }
        }
    }

    private func sectionHeader(title: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.headline)
            Spacer()
        }
        .textCase(nil)
    }
    
    // MARK: - Private methods
    private func matchSearch(_ poll: Poll) -> Bool {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return poll.title.localizedCaseInsensitiveContains(q)
        || poll.options.contains(where: { $0.localizedCaseInsensitiveContains(q) })
    }
}
