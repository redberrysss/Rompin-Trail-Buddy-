import SwiftUI
import SwiftData

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FacilitatorStudentsView: View {
    @Query private var participants: [Participant]
    @Query private var sessions: [ActivitySession]
    @State private var searchText = ""
    @State private var cloudParticipants: [FSParticipant] = []
    @State private var cloudSessions: [FSSession] = []

    private var allParticipants: [Participant] {
        var seen = Set(participants.map { $0.id })
        var result = participants

        for cp in cloudParticipants {
            if let cpId = cp.id, let uuid = UUID(uuidString: cpId), !seen.contains(uuid) {
                seen.insert(uuid)
                let p = Participant(name: cp.name)
                p.id = uuid
                result.append(p)
            }
        }

        for cs in cloudSessions {
            if let pid = UUID(uuidString: cs.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let p = Participant(name: "Peserta")
                p.id = pid
                result.append(p)
            }
        }

        return result
    }

    var body: some View {
        NavigationStack {
            List {
                if allParticipants.isEmpty {
                    emptyState
                } else {
                    ForEach(filteredParticipants) { participant in
                        NavigationLink {
                            FacilitatorParticipantDetailView(participant: participant)
                        } label: {
                            studentRow(participant)
                        }
                    }
                }
            }
            .navigationTitle("Pelajar")
            .searchable(text: $searchText, prompt: "Cari pelajar...")
            .background(AppTheme.creamBackground.ignoresSafeArea())
            .scrollContentBackground(.hidden)
        }
        .task {
            await loadCloudParticipants()
        }
    }

    private func loadCloudParticipants() async {
        if let groupCode = GroupService.shared.currentGroupCode {
            do {
                let gs = GroupService.shared
                async let p = gs.fetchGroupParticipants(code: groupCode)
                async let s = gs.fetchGroupSessions(code: groupCode)
                cloudParticipants = try await p
                cloudSessions = try await s
                return
            } catch {}
        }
        guard let userId = AuthenticationService.shared.currentUser?.uid else { return }
        do {
            let fs = FirebaseDataService.shared
            async let participants = fs.fetchParticipants(for: userId)
            async let sessions = fs.fetchAllSessions(for: userId)
            cloudParticipants = try await participants
            cloudSessions = try await sessions
        } catch {}
    }

    private var filteredParticipants: [Participant] {
        if searchText.isEmpty { return allParticipants }
        return allParticipants.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3.slash.fill")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.secondaryText)
            Text("Tiada pelajar")
                .font(AppTheme.headlineFont)
                .foregroundColor(AppTheme.darkGreen)
            Text("Pelajar akan muncul selepas mendaftar dan memulakan aktiviti.")
                .font(AppTheme.bodyFont)
                .foregroundColor(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .listRowBackground(Color.clear)
    }

    private func studentRow(_ participant: Participant) -> some View {
        let localSessions = sessions.filter { $0.participantID == participant.id }
        let cloudParticipantSessions = cloudSessions.filter { $0.participantId == participant.id.uuidString }
        let completedSessions = localSessions.filter { $0.isCompleted }.count + cloudParticipantSessions.filter { $0.isCompleted }.count
        let totalSessions = localSessions.count + cloudParticipantSessions.count
        let score = totalSessions > 0 ? ((localSessions.reduce(0.0) { $0 + $1.progress } + cloudParticipantSessions.reduce(0.0) { $0 + $1.progress }) / Double(totalSessions)) * 100 : 0

        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: participant.avatarColor))
                    .frame(width: 44, height: 44)
                Text(participant.name.prefix(1).uppercased())
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(participant.name)
                    .font(AppTheme.subheadline)
                    .foregroundColor(AppTheme.darkGreen)

                HStack(spacing: 4) {
                    ForEach(0..<4) { i in
                        Image(systemName: i < completedSessions ? "star.fill" : "star")
                            .font(.system(size: 10))
                            .foregroundColor(AppTheme.softYellow)
                    }
                    if completedSessions < 4 {
                        Text("\(completedSessions)/4")
                            .font(AppTheme.captionFont)
                            .foregroundColor(AppTheme.secondaryText)
                    }
                }
            }

            Spacer()

            Text("\(score, specifier: "%.0f")%")
                .font(AppTheme.headlineFont)
                .foregroundColor(score >= 80 ? .green : score >= 50 ? .orange : .red)
        }
        .padding(.vertical, 4)
    }
}
