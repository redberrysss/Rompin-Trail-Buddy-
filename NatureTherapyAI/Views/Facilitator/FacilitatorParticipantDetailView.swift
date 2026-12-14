import SwiftUI
import SwiftData

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FacilitatorParticipantDetailView: View {
    let participant: Participant

    @Query private var sessions: [ActivitySession]
    @Query private var observations: [ObservationRecord]
    @Query private var sensoryRecords: [SensoryRecord]
    @Query private var treasureRecords: [TreasureRecord]
    @Query private var artworks: [ArtworkRecord]

    @State private var selectedTab = 0
    @State private var cloudSessions: [FSSession] = []
    @State private var cloudObservations: [FSObservation] = []
    @State private var cloudSensory: [FSSensoryRecord] = []
    @State private var cloudTreasures: [FSTreasureRecord] = []
    @State private var cloudArtworks: [FSArtworkRecord] = []
    @State private var cloudImages: [(image: UIImage, label: String)] = []
    @State private var isLoadingCloud = false

    private var participantSessions: [ActivitySession] {
        sessions.filter { $0.participantID == participant.id }
    }

    private var participantCloudSessions: [FSSession] {
        let pid = participant.id.uuidString
        return cloudSessions.filter { $0.participantId == pid }
    }

    private var participantObservations: [ObservationRecord] {
        observations.filter { $0.participantID == participant.id }
    }

    private var participantSensory: [SensoryRecord] {
        sensoryRecords.filter { $0.participantID == participant.id }
    }

    private var participantTreasures: [TreasureRecord] {
        treasureRecords.filter { $0.participantID == participant.id }
    }

    private var participantArtworks: [ArtworkRecord] {
        artworks.filter { $0.participantID == participant.id }
    }

    private var allImages: [(image: UIImage, label: String)] {
        var result: [(UIImage, String)] = []
        for obs in participantObservations {
            if let path = obs.imagePath, let img = ImageStorageService.shared.loadImage(at: path) {
                result.append((img, obs.objectName))
            }
        }
        for rec in participantSensory {
            if let path = rec.imagePath, let img = ImageStorageService.shared.loadImage(at: path) {
                result.append((img, "Sensori Stesen \(rec.stationNumber)"))
            }
        }
        for item in participantTreasures {
            if let path = item.imagePath, let img = ImageStorageService.shared.loadImage(at: path) {
                result.append((img, item.itemName))
            }
        }
        for art in participantArtworks {
            if let img = ImageStorageService.shared.loadImage(at: art.artworkImagePath) {
                result.append((img, "Seni: \(art.title)"))
            }
        }
        result.append(contentsOf: cloudImages)
        return result
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                profileHeader
                scoreSummary
                activityBreakdown
                if !allImages.isEmpty || isLoadingCloud {
                    imageGallerySection
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(participant.name)
        .navigationBarTitleDisplayMode(.large)
        .task {
            await loadCloudData()
        }
    }

    private func loadCloudData() async {
        let pid = participant.id.uuidString
        isLoadingCloud = true

        if let groupCode = GroupService.shared.currentGroupCode {
            do {
                let gs = GroupService.shared
                async let s = gs.fetchGroupSessions(code: groupCode)
                async let obs = gs.fetchGroupObservations(code: groupCode)
                async let sr = gs.fetchGroupSensoryRecords(code: groupCode)
                async let tr = gs.fetchGroupTreasureRecords(code: groupCode)
                async let ar = gs.fetchGroupArtworks(code: groupCode)
                let allSessions = try await s
                let allObs = try await obs
                let allSr = try await sr
                let allTr = try await tr
                let allAr = try await ar
                cloudSessions = allSessions.filter { $0.participantId == pid }
                cloudObservations = allObs.filter { $0.participantId == pid }
                cloudSensory = allSr.filter { $0.participantId == pid }
                cloudTreasures = allTr.filter { $0.participantId == pid }
                cloudArtworks = allAr.filter { $0.participantId == pid }
                await loadCloudImages()
            } catch {
                await loadPersonalCloudData(pid: pid)
            }
        } else {
            await loadPersonalCloudData(pid: pid)
        }
        isLoadingCloud = false
    }

    private func loadPersonalCloudData(pid: String) async {
        guard let userId = AuthenticationService.shared.currentUser?.uid else { return }
        do {
            let fs = FirebaseDataService.shared
            async let s = fs.fetchAllSessions(for: userId)
            async let obs = fs.fetchAllObservations(for: userId)
            async let sr = fs.fetchAllSensoryRecords(for: userId)
            async let tr = fs.fetchAllTreasureRecords(for: userId)
            async let ar = fs.fetchAllArtworks(for: userId)
            let allSessions = try await s
            let allObs = try await obs
            let allSr = try await sr
            let allTr = try await tr
            let allAr = try await ar
            cloudSessions = allSessions.filter { $0.participantId == pid }
            cloudObservations = allObs.filter { $0.participantId == pid }
            cloudSensory = allSr.filter { $0.participantId == pid }
            cloudTreasures = allTr.filter { $0.participantId == pid }
            cloudArtworks = allAr.filter { $0.participantId == pid }
            await loadCloudImages()
        } catch {
            // Cloud fetch failed
        }
    }

    private func loadCloudImages() async {
        var images: [(UIImage, String)] = []
        for o in cloudObservations {
            if let url = o.imageDownloadURL, !url.isEmpty {
                if let img = await FirebaseDataService.shared.loadImageFromURL(url) {
                    images.append((img, o.objectName))
                }
            }
        }
        for s in cloudSensory {
            if let url = s.imageDownloadURL, !url.isEmpty {
                if let img = await FirebaseDataService.shared.loadImageFromURL(url) {
                    images.append((img, "Sensori Stesen \(s.stationNumber)"))
                }
            }
        }
        for t in cloudTreasures {
            if let url = t.imageDownloadURL, !url.isEmpty {
                if let img = await FirebaseDataService.shared.loadImageFromURL(url) {
                    images.append((img, t.itemName))
                }
            }
        }
        for a in cloudArtworks {
            if let url = a.artworkDownloadURL, !url.isEmpty {
                if let img = await FirebaseDataService.shared.loadImageFromURL(url) {
                    images.append((img, "Seni: \(a.title)"))
                }
            }
        }
        cloudImages = images
    }

    private var profileHeader: some View {
        VStack(spacing: 8) {
            Circle()
                .fill(Color.purple.opacity(0.3))
                .frame(width: 80, height: 80)
                .overlay {
                    Text(participant.name.prefix(1).uppercased())
                        .font(.largeTitle.bold())
                        .foregroundColor(.purple)
                }

            Text(participant.name)
                .font(AppTheme.titleFont)
                .foregroundColor(AppTheme.darkGreen)

            let total = participantSessions.count + participantCloudSessions.count
            let completed = participantSessions.filter { $0.isCompleted }.count + participantCloudSessions.filter { $0.isCompleted }.count
            let cloudTotal = cloudObservations.count + cloudSensory.count + cloudTreasures.count + cloudArtworks.count
            Text("\(completed) / \(total) aktiviti selesai\(cloudTotal > 0 ? " • \(cloudTotal) rekod cloud" : "")")
                .font(AppTheme.captionFont)
                .foregroundColor(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var scoreSummary: some View {
        let score = overallScore
        let emoji = score >= 80 ? "🌟" : score >= 50 ? "👍" : "💪"

        return VStack(spacing: 8) {
            HStack {
                Text(emoji)
                    .font(.system(size: 32))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Skor Keseluruhan")
                        .font(AppTheme.captionFont)
                        .foregroundColor(AppTheme.secondaryText)
                    Text("\(score, specifier: "%.0f")%")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(scoreColor(score))
                }
                Spacer()
            }
            SwiftUI.ProgressView(value: score / 100)
                .tint(scoreColor(score))
        }
        .padding()
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var activityBreakdown: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Aktiviti").font(AppTheme.bodyFont).foregroundColor(AppTheme.darkGreen)

            let activities: [(name: String, emoji: String, progress: Double, items: Int)] = [
                ("Jelajah Hutan", "🌳", activityProgress(1), participantObservations.count + cloudObservations.count),
                ("Sensori Alam", "🌿", activityProgress(2), participantSensory.count + cloudSensory.count),
                ("Treasure Hunt", "🗺️", activityProgress(3), participantTreasures.count + cloudTreasures.count),
                ("Seni Alam", "🎨", activityProgress(4), participantArtworks.count + cloudArtworks.count),
            ]

            ForEach(activities.indices, id: \.self) { i in
                let act = activities[i]
                HStack {
                    Text(act.emoji).font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(act.name)
                            .font(AppTheme.bodyFont)
                            .foregroundColor(AppTheme.darkGreen)
                        Text("\(act.items) item dikumpul")
                            .font(AppTheme.smallCaption)
                            .foregroundColor(AppTheme.secondaryText)
                    }
                    Spacer()
                    Text("\(act.progress * 100, specifier: "%.0f")%")
                        .font(.headline.bold())
                        .foregroundColor(scoreColor(act.progress * 100))
                }
                SwiftUI.ProgressView(value: act.progress)
                    .tint(scoreColor(act.progress * 100))
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var imageGallerySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Galeri Gambar (\(allImages.count))")
                    .font(AppTheme.bodyFont)
                    .foregroundColor(AppTheme.darkGreen)
                if isLoadingCloud {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }

            if allImages.isEmpty && isLoadingCloud {
                VStack {
                    ProgressView()
                    Text("Memuat gambar dari cloud...")
                        .font(AppTheme.smallCaption)
                        .foregroundColor(AppTheme.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(allImages.indices, id: \.self) { index in
                        VStack(spacing: 4) {
                            Image(uiImage: allImages[index].image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .clipped()
                            Text(allImages[index].label)
                                .font(AppTheme.smallCaption)
                                .foregroundColor(AppTheme.secondaryText)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var overallScore: Double {
        let localProgresses = participantSessions.map { $0.progress }
        let cloudProgresses = participantCloudSessions.map { $0.progress }
        let allProgresses = localProgresses + cloudProgresses
        guard !allProgresses.isEmpty else { return 0 }
        return allProgresses.reduce(0.0, +) / Double(allProgresses.count) * 100
    }

    private func activityProgress(_ number: Int) -> Double {
        let actSessions = participantSessions.filter { $0.activityNumber == number }
        let actCloudSessions = participantCloudSessions.filter { $0.activityNumber == number }
        let allProgresses = actSessions.map { $0.progress } + actCloudSessions.map { $0.progress }
        guard !allProgresses.isEmpty else { return 0 }
        return allProgresses.reduce(0.0, +) / Double(allProgresses.count)
    }

    private func scoreColor(_ score: Double) -> Color {
        score >= 80 ? .green : score >= 50 ? .orange : .red
    }
}
