import SwiftUI
import SwiftData

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FacilitatorReportsView: View {
    @Query private var participants: [Participant]
    @Query private var sessions: [ActivitySession]
    @Query private var observations: [ObservationRecord]
    @Query private var sensoryRecords: [SensoryRecord]
    @Query private var treasureRecords: [TreasureRecord]
    @Query private var artworks: [ArtworkRecord]

    @State private var cloudSessions: [FSSession] = []
    @State private var cloudObservations: [FSObservation] = []
    @State private var cloudSensory: [FSSensoryRecord] = []
    @State private var cloudTreasures: [FSTreasureRecord] = []
    @State private var cloudArtworks: [FSArtworkRecord] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    reportSummaryCard
                    activityCompletionCard
                    recentActivityCard
                }
                .padding(.horizontal, AppTheme.standardPadding)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
            .background(AppTheme.creamBackground.ignoresSafeArea())
            .navigationTitle("Laporan")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            await loadCloudData()
        }
    }

    private func loadCloudData() async {
        if let groupCode = GroupService.shared.currentGroupCode {
            do {
                let gs = GroupService.shared
                async let s = gs.fetchGroupSessions(code: groupCode)
                async let o = gs.fetchGroupObservations(code: groupCode)
                async let sr = gs.fetchGroupSensoryRecords(code: groupCode)
                async let tr = gs.fetchGroupTreasureRecords(code: groupCode)
                async let ar = gs.fetchGroupArtworks(code: groupCode)
                cloudSessions = try await s
                cloudObservations = try await o
                cloudSensory = try await sr
                cloudTreasures = try await tr
                cloudArtworks = try await ar
            } catch {
                await loadPersonalCloudData()
            }
        } else {
            await loadPersonalCloudData()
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
            cloudSessions = try await s
            cloudObservations = try await o
            cloudSensory = try await sr
            cloudTreasures = try await tr
            cloudArtworks = try await ar
        } catch {
            // Cloud fetch failed
        }
    }

    private var reportSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .foregroundColor(AppTheme.forestGreen)
                Text("Ringkasan Kumpulan")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(AppTheme.darkGreen)
                Spacer()
            }

            let totalParticipants = participants.count
            let totalSessions = sessions.count + cloudSessions.count
            let completedSessions = sessions.filter { $0.isCompleted }.count + cloudSessions.filter { $0.isCompleted }.count
            let completionRate = totalSessions > 0 ? Double(completedSessions) / Double(totalSessions) * 100 : 0

            HStack(spacing: 0) {
                reportItem(value: "\(totalParticipants)", label: "Pelajar", icon: "person.3.fill", color: AppTheme.softBlue)
                Divider().frame(height: 40)
                reportItem(value: "\(completedSessions)", label: "Selesai", icon: "checkmark.circle.fill", color: AppTheme.successGreen)
                Divider().frame(height: 40)
                reportItem(value: "\(Int(completionRate))%", label: "Kadar", icon: "chart.line.uptrend.xyaxis", color: AppTheme.softOrange)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                .fill(AppTheme.cardBackground)
                .shadow(color: AppTheme.cardShadow, radius: AppTheme.cardShadowRadius, x: 0, y: 4)
        )
    }

    private func reportItem(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            Text(value)
                .font(AppTheme.headlineFont)
                .foregroundColor(AppTheme.darkGreen)
            Text(label)
                .font(AppTheme.captionFont)
                .foregroundColor(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }

    private var activityCompletionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "rectangle.stack.fill")
                    .foregroundColor(AppTheme.forestGreen)
                Text("Aktiviti")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(AppTheme.darkGreen)
                Spacer()
            }

            let activityNames = ["Jelajah Hutan", "Aktiviti Sensori", "Treasure Hunt", "Seni Alam"]
            ForEach(Array(activityNames.enumerated()), id: \.offset) { index, name in
                let localCount = sessions.filter { $0.activityNumber == index + 1 && $0.isCompleted }.count
                let cloudCount = cloudSessions.filter { $0.activityNumber == index + 1 && $0.isCompleted }.count
                let count = localCount + cloudCount
                HStack {
                    Text(name)
                        .font(AppTheme.bodyFont)
                        .foregroundColor(AppTheme.darkGreen)
                    Spacer()
                    Text("\(count) selesai")
                        .font(AppTheme.captionFont)
                        .foregroundColor(count > 0 ? AppTheme.successGreen : AppTheme.secondaryText)
                }
                if index < activityNames.count - 1 {
                    Divider()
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

    private var recentActivityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(AppTheme.forestGreen)
                Text("Aktiviti Terkini")
                    .font(AppTheme.headlineFont)
                    .foregroundColor(AppTheme.darkGreen)
                Spacer()
            }

            let localRecent = sessions.sorted(by: { $0.startedAt > $1.startedAt })
            let cloudRecent = cloudSessions.sorted(by: { $0.startedAt > $1.startedAt })
            let recentSessions: ArraySlice<FSSession> = cloudRecent.prefix(5)
            if localRecent.isEmpty && recentSessions.isEmpty {
                Text("Belum ada aktiviti")
                    .font(AppTheme.bodyFont)
                    .foregroundColor(AppTheme.secondaryText)
            } else {
                ForEach(Array(recentSessions)) { session in
                    HStack {
                        Circle()
                            .fill(session.isCompleted ? AppTheme.successGreen : AppTheme.softOrange)
                            .frame(width: 10, height: 10)
                        Text("Aktiviti \(session.activityNumber)")
                            .font(AppTheme.bodyFont)
                            .foregroundColor(AppTheme.darkGreen)
                        Spacer()
                        Text(session.isCompleted ? "Selesai" : "Dalam proses")
                            .font(AppTheme.captionFont)
                            .foregroundColor(session.isCompleted ? AppTheme.successGreen : AppTheme.softOrange)
                    }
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
}
