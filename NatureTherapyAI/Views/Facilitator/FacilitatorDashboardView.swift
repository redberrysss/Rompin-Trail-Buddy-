import SwiftUI
import SwiftData

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct ParticipantEntry: Identifiable {
    let id: UUID
    let name: String
    let isVirtual: Bool
}

struct FacilitatorDashboardView: View {
    @Environment(AuthenticationViewModel.self) private var authVM
    @Environment(\.modelContext) private var modelContext
    @Query private var participants: [Participant]
    @Query private var sessions: [ActivitySession]
    @Query private var observations: [ObservationRecord]

    @State private var searchText = ""
    @State private var cloudSessions: [FSSession] = []
    @State private var cloudObservations: [FSObservation] = []
    @State private var cloudSensory: [FSSensoryRecord] = []
    @State private var cloudTreasures: [FSTreasureRecord] = []
    @State private var cloudArtworks: [FSArtworkRecord] = []
    @State private var cloudParticipants: [FSParticipant] = []
    @State private var isLoadingCloud = false
    @State private var showGroupSheet = false
    @State private var groupCodeInput = ""
    @State private var isCreatingGroup = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    private var participantEntries: [ParticipantEntry] {
        var nameMap: [UUID: String] = [:]
        for p in participants {
            nameMap[p.id] = p.name
        }
        for cp in cloudParticipants {
            if let cpId = cp.id, let uuid = UUID(uuidString: cpId) {
                if nameMap[uuid] == nil {
                    nameMap[uuid] = cp.name
                }
            }
        }

        var seen = Set<UUID>()
        var entries: [ParticipantEntry] = []

        for p in participants {
            seen.insert(p.id)
            entries.append(ParticipantEntry(id: p.id, name: p.name, isVirtual: false))
        }

        for s in sessions {
            if !seen.contains(s.participantID) {
                seen.insert(s.participantID)
                let name = nameMap[s.participantID] ?? "Peserta"
                entries.append(ParticipantEntry(id: s.participantID, name: name, isVirtual: true))
            }
        }

        for o in observations {
            if !seen.contains(o.participantID) {
                seen.insert(o.participantID)
                let name = nameMap[o.participantID] ?? "Peserta"
                entries.append(ParticipantEntry(id: o.participantID, name: name, isVirtual: true))
            }
        }

        for cs in cloudSessions {
            if let pid = UUID(uuidString: cs.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let name = nameMap[pid] ?? "Peserta"
                entries.append(ParticipantEntry(id: pid, name: name, isVirtual: true))
            }
        }

        for co in cloudObservations {
            if let pid = UUID(uuidString: co.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let name = nameMap[pid] ?? "Peserta"
                entries.append(ParticipantEntry(id: pid, name: name, isVirtual: true))
            }
        }

        for cs in cloudSensory {
            if let pid = UUID(uuidString: cs.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let name = nameMap[pid] ?? "Peserta"
                entries.append(ParticipantEntry(id: pid, name: name, isVirtual: true))
            }
        }

        for ct in cloudTreasures {
            if let pid = UUID(uuidString: ct.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let name = nameMap[pid] ?? "Peserta"
                entries.append(ParticipantEntry(id: pid, name: name, isVirtual: true))
            }
        }

        for ca in cloudArtworks {
            if let pid = UUID(uuidString: ca.participantId), !seen.contains(pid) {
                seen.insert(pid)
                let name = nameMap[pid] ?? "Peserta"
                entries.append(ParticipantEntry(id: pid, name: name, isVirtual: true))
            }
        }

        return entries
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    welcomeHeader
                    groupStatusCard
                    statsGrid
                    quickActionsRow
                    participantsSection
                }
                .padding(.horizontal, AppTheme.standardPadding)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
            .background(AppTheme.creamBackground.ignoresSafeArea())
            .navigationTitle("Fasilitator")
            .navigationBarTitleDisplayMode(.large)
        }
        .onAppear {
            ensureOrphanedParticipants()
            loadCloudData()
        }
        .sheet(isPresented: $showGroupSheet) {
            groupManagementSheet
        }
    }

    private func loadCloudData() {
        isLoadingCloud = true
        Task {
            if let groupCode = GroupService.shared.currentGroupCode {
                do {
                    let gs = GroupService.shared
                    async let s = gs.fetchGroupSessions(code: groupCode)
                    async let o = gs.fetchGroupObservations(code: groupCode)
                    async let sr = gs.fetchGroupSensoryRecords(code: groupCode)
                    async let tr = gs.fetchGroupTreasureRecords(code: groupCode)
                    async let ar = gs.fetchGroupArtworks(code: groupCode)
                    async let cp = gs.fetchGroupParticipants(code: groupCode)
                    cloudSessions = try await s
                    cloudObservations = try await o
                    cloudSensory = try await sr
                    cloudTreasures = try await tr
                    cloudArtworks = try await ar
                    cloudParticipants = try await cp
                } catch {
                    await loadPersonalCloudData()
                }
            } else {
                await loadPersonalCloudData()
            }
            isLoadingCloud = false
        }
    }

    private func loadPersonalCloudData() async {
        guard let userId = AuthenticationService.shared.currentUser?.uid else { return }
        do {
            let fs = FirebaseDataService.shared
            async let s = fs.fetchAllSessions(for: userId)
            async let o = fs.fetchAllObservations(for: userId)
            async let sr = fs.fetchAllSensoryRecords(for: userId)
            async let tr = fs.fetchAllTreasureRecords(for: userId)
            async let ar = fs.fetchAllArtworks(for: userId)
            async let cp = fs.fetchParticipants(for: userId)
            cloudSessions = try await s
            cloudObservations = try await o
            cloudSensory = try await sr
            cloudTreasures = try await tr
            cloudArtworks = try await ar
            cloudParticipants = try await cp
        } catch {
            // Personal cloud fetch also failed
        }
    }

    private func ensureOrphanedParticipants() {
        let existingIDs = Set(participants.map { $0.id })
        var toCreate: [(UUID, String)] = []

        var nameMap: [UUID: String] = [:]
        for cp in cloudParticipants {
            if let cpId = cp.id, let uuid = UUID(uuidString: cpId) {
                nameMap[uuid] = cp.name
            }
        }

        let seenFromSessions = Set(sessions.map { $0.participantID })
        for pid in seenFromSessions {
            if !existingIDs.contains(pid) {
                toCreate.append((pid, nameMap[pid] ?? "Peserta"))
            }
        }

        let seenFromObservations = Set(observations.map { $0.participantID })
        for pid in seenFromObservations {
            if !existingIDs.contains(pid) {
                if !toCreate.contains(where: { $0.0 == pid }) {
                    toCreate.append((pid, nameMap[pid] ?? "Peserta"))
                }
            }
        }

        for (pid, name) in toCreate {
            let participant = Participant(name: name)
            participant.id = pid
            modelContext.insert(participant)
        }
        if !toCreate.isEmpty {
            try? modelContext.save()
        }
    }

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Selamat datang, \(authVM.currentUserName ?? "Fasilitator")")
                        .font(AppTheme.titleFont)
                        .foregroundColor(AppTheme.darkGreen)
                    Text("Panel kawalan kumpulan")
                        .font(AppTheme.bodyFont)
                        .foregroundColor(AppTheme.secondaryText)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(AppTheme.lightGreen.opacity(0.3))
                        .frame(width: 56, height: 56)
                    Image(systemName: "person.fill.gearshape")
                        .font(.title2)
                        .foregroundColor(AppTheme.forestGreen)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                .fill(AppTheme.cardBackground)
                .shadow(color: AppTheme.cardShadow, radius: AppTheme.cardShadowRadius, x: 0, y: 4)
        )
    }

    private var statsGrid: some View {
        let total = participantEntries.count
        let localActive = sessions.filter { !$0.isCompleted }.count
        let localCompleted = sessions.filter { $0.isCompleted }.count
        let cloudActive = cloudSessions.filter { !$0.isCompleted }.count
        let cloudCompleted = cloudSessions.filter { $0.isCompleted }.count
        let active = max(localActive, cloudActive)
        let completed = max(localCompleted, cloudCompleted)
        let discoveries = observations.count + cloudObservations.count + cloudSensory.count + cloudTreasures.count + cloudArtworks.count

        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            statCard(value: "\(total)", label: "Peserta", icon: "person.3.fill", color: AppTheme.softBlue)
            statCard(value: "\(active)", label: "Aktif", icon: "play.fill", color: AppTheme.softOrange)
            statCard(value: "\(completed)", label: "Selesai", icon: "checkmark.circle.fill", color: AppTheme.successGreen)
            statCard(value: "\(discoveries)", label: "Penemuan", icon: "star.fill", color: AppTheme.softYellow)
        }
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(value)
                .font(AppTheme.titleFont)
                .foregroundColor(AppTheme.darkGreen)
            Text(label)
                .font(AppTheme.captionFont)
                .foregroundColor(AppTheme.secondaryText)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                .fill(AppTheme.cardBackground)
                .shadow(color: AppTheme.cardShadow, radius: AppTheme.cardShadowRadius, x: 0, y: 4)
        )
    }

    private var quickActionsRow: some View {
        HStack(spacing: 16) {
            NavigationLink {
                FacilitatorStudentsView()
            } label: {
                quickActionButton(icon: "person.badge.plus", label: "Tambah Pelajar", color: AppTheme.forestGreen)
            }
            .buttonStyle(.plain)

            NavigationLink {
                FacilitatorActivitiesView()
            } label: {
                quickActionButton(icon: "rectangle.stack.fill", label: "Aktiviti", color: AppTheme.softBlue)
            }
            .buttonStyle(.plain)

            NavigationLink {
                FacilitatorReportsView()
            } label: {
                quickActionButton(icon: "doc.text.fill", label: "Laporan", color: AppTheme.softOrange)
            }
            .buttonStyle(.plain)
        }
    }

    private func quickActionButton(icon: String, label: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.white)
                .frame(width: 48, height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(color)
                        .shadow(color: color.opacity(0.3), radius: 6, x: 0, y: 3)
                )
            Text(label)
                .font(AppTheme.captionFont)
                .foregroundColor(AppTheme.darkGreen)
        }
        .frame(maxWidth: .infinity)
    }

    private var participantsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "person.2.fill")
                    .foregroundColor(AppTheme.forestGreen)
                Text("Senarai Peserta")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(AppTheme.darkGreen)
                Spacer()
                Text("\(participantEntries.count) orang")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
            }

            if participantEntries.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.slash.fill")
                        .font(.system(size: 40))
                        .foregroundColor(AppTheme.secondaryText)
                    Text("Tiada peserta lagi")
                        .font(AppTheme.bodyFont)
                        .foregroundColor(AppTheme.secondaryText)
                    Text("Peserta akan muncul selepas mereka mendaftar.")
                        .font(AppTheme.captionFont)
                        .foregroundColor(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                        .fill(AppTheme.cardBackground)
                )
            } else {
                ForEach(participantEntries) { entry in
                    let display = participants.first(where: { $0.id == entry.id })
                        ?? ParticipantEntry.makeTempParticipant(entry: entry)
                    NavigationLink {
                        FacilitatorParticipantDetailView(participant: display)
                    } label: {
                        participantRow(entry: entry)
                    }
                }
            }
        }
    }

    private func participantRow(entry: ParticipantEntry) -> some View {
        let localParticipantSessions = sessions.filter { $0.participantID == entry.id }
        let cloudParticipantSessions = cloudSessions.filter {
            UUID(uuidString: $0.participantId) == entry.id
        }
        let allCompleted = localParticipantSessions.filter { $0.isCompleted }.count + cloudParticipantSessions.filter { $0.isCompleted }.count
        let allTotal = localParticipantSessions.count + cloudParticipantSessions.count
        let score = calculateScore(for: entry.id)

        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: entry.avatarColor))
                    .frame(width: 48, height: 48)
                Text(entry.name.prefix(1).uppercased())
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(entry.name)
                        .font(AppTheme.subheadline)
                        .foregroundColor(AppTheme.darkGreen)
                    if entry.isVirtual {
                        Text("(auto)")
                            .font(AppTheme.smallCaption)
                            .foregroundColor(AppTheme.secondaryText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.dividerColor.opacity(0.5))
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: "rectangle.stack.fill")
                        .font(.system(size: 10))
                    Text("\(allTotal) aktiviti")
                        .font(AppTheme.captionFont)
                    if allCompleted > 0 {
                        Text("• \(allCompleted) selesai")
                            .font(AppTheme.captionFont)
                            .foregroundColor(AppTheme.successGreen)
                    }
                }
                .foregroundColor(AppTheme.secondaryText)

                if allTotal > 0 {
                    let pct = Double(allCompleted) / Double(max(allTotal, 1))
                    SwiftUI.ProgressView(value: pct)
                        .tint(AppTheme.forestGreen)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(score, specifier: "%.0f")%")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(scoreColor(score))
                Text("Skor")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius)
                .fill(AppTheme.cardBackground)
                .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
        )
        .padding(.horizontal, 2)
    }

    private func calculateScore(for participantID: UUID) -> Double {
        let localParticipantSessions = sessions.filter { $0.participantID == participantID }
        let cloudParticipantSessions = cloudSessions.filter {
            UUID(uuidString: $0.participantId) == participantID
        }
        let allSessions = localParticipantSessions.map { $0.progress } + cloudParticipantSessions.map { $0.progress }
        guard !allSessions.isEmpty else { return 0 }
        let total = allSessions.reduce(0.0, +)
        return (total / Double(allSessions.count)) * 100
    }

    private func scoreColor(_ score: Double) -> Color {
        score >= 80 ? AppTheme.successGreen : score >= 50 ? AppTheme.softOrange : AppTheme.gentleCoral
    }

    // MARK: - Group Management

    private var groupStatusCard: some View {
        let groupCode = GroupService.shared.currentGroupCode

        return VStack(spacing: 12) {
            HStack {
                Image(systemName: "person.3.fill")
                    .foregroundColor(AppTheme.forestGreen)
                Text("Kumpulan")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(AppTheme.darkGreen)
                Spacer()
                if let code = groupCode {
                    Text(code)
                        .font(.system(.headline, design: .monospaced))
                        .foregroundColor(AppTheme.forestGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppTheme.lightGreen.opacity(0.3))
                        .clipShape(Capsule())
                }
            }

            if let code = groupCode {
                Text("Semua peserta dalam kumpulan ini akan sync data secara automatik.")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 12) {
                    Button {
                        UIPasteboard.general.string = code
                        successMessage = "Kod disalin!"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { successMessage = nil }
                    } label: {
                        Label("Salin Kod", systemImage: "doc.on.doc")
                            .font(AppTheme.captionFont)
                            .foregroundColor(AppTheme.forestGreen)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.lightGreen.opacity(0.2))
                            .clipShape(Capsule())
                    }

                    Button {
                        showGroupSheet = true
                    } label: {
                        Label("Tukar Kumpulan", systemImage: "arrow.triangle.2.circlepath")
                            .font(AppTheme.captionFont)
                            .foregroundColor(AppTheme.softOrange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.softOrange.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Sila create atau sertai kumpulan untuk sync data dengan peserta.")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    showGroupSheet = true
                } label: {
                    Label("Sertai / Create Kumpulan", systemImage: "plus.circle.fill")
                        .font(AppTheme.subheadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.forestGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            if let msg = successMessage {
                Text(msg)
                    .font(AppTheme.smallCaption)
                    .foregroundColor(AppTheme.successGreen)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                .fill(AppTheme.cardBackground)
                .shadow(color: AppTheme.cardShadow, radius: AppTheme.cardShadowRadius, x: 0, y: 4)
        )
    }

    private var groupManagementSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "person.3.sequence.fill")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.forestGreen)

                    Text("Urus Kumpulan")
                        .font(AppTheme.titleFont)
                        .foregroundColor(AppTheme.darkGreen)

                    Text("Cipta kumpulan baru atau sertai kumpulan sedia ada.")
                        .font(AppTheme.bodyFont)
                        .foregroundColor(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                VStack(spacing: 16) {
                    Button {
                        Task { await createNewGroup() }
                    } label: {
                        HStack {
                            if isCreatingGroup {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "plus.circle.fill")
                            }
                            Text(isCreatingGroup ? "Mencipta..." : "Cipta Kumpulan Baru")
                        }
                        .font(AppTheme.bodyFont)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.forestGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(isCreatingGroup)

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Atau sertai kumpulan sedia ada:")
                                .font(AppTheme.captionFont)
                                .foregroundColor(AppTheme.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 12) {
                        TextField("Kod Kumpulan", text: $groupCodeInput)
                            .textFieldStyle(.plain)
                            .font(.system(.body, design: .monospaced))
                            .autocapitalization(.allCharacters)
                            .disableAutocorrection(true)
                            .padding()
                            .background(AppTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(AppTheme.dividerColor, lineWidth: 1)
                            )

                        Button {
                            Task { await joinExistingGroup() }
                        } label: {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.title2)
                                .foregroundColor(groupCodeInput.count >= 6 ? AppTheme.forestGreen : AppTheme.dividerColor)
                        }
                        .disabled(groupCodeInput.count < 6)
                    }
                }

                if let error = errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(error)
                            .font(AppTheme.captionFont)
                            .foregroundColor(.red)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .background(AppTheme.creamBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Tutup") { showGroupSheet = false }
                        .foregroundColor(AppTheme.forestGreen)
                }
            }
        }
    }

    private func createNewGroup() async {
        guard let userId = AuthenticationService.shared.currentUser?.uid else { return }
        guard let userName = authVM.currentUserName else { return }
        isCreatingGroup = true
        errorMessage = nil
        do {
            let code = try await GroupService.shared.createGroup(facilitatorId: userId, facilitatorName: userName)
            successMessage = "Kumpulan \(code) dicipta!"
            showGroupSheet = false
            loadCloudData()
        } catch {
            errorMessage = "Gagal mencipta kumpulan: \(error.localizedDescription)"
        }
        isCreatingGroup = false
    }

    private func joinExistingGroup() async {
        guard let userId = AuthenticationService.shared.currentUser?.uid else { return }
        guard let userName = authVM.currentUserName else { return }
        let code = groupCodeInput.uppercased().trimmingCharacters(in: .whitespaces)
        guard code.count >= 6 else {
            errorMessage = "Kod kumpulan mesti sekurang-kurangnya 6 aksara."
            return
        }
        errorMessage = nil
        do {
            try await GroupService.shared.joinGroup(code: code, userId: userId, userName: userName)
            successMessage = "Berjaya sertai kumpulan \(code)!"
            showGroupSheet = false
            groupCodeInput = ""
            loadCloudData()
        } catch {
            errorMessage = "Gagal sertai kumpulan: \(error.localizedDescription)"
        }
    }
}

extension ParticipantEntry {
    var avatarColor: String {
        let colors = ["2E7D32", "2196F3", "FF9800", "9C27B0", "F44336", "00BCD4", "FF5722", "607D8B"]
        let index = abs(name.hash) % colors.count
        return colors[index]
    }

    static func makeTempParticipant(entry: ParticipantEntry) -> Participant {
        let p = Participant(name: entry.name)
        p.id = entry.id
        return p
    }
}
