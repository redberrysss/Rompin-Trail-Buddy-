import Foundation
import OSLog

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

#if canImport(FirebaseStorage)
import FirebaseStorage
#endif

import UIKit

@MainActor
final class FirebaseDataService: ObservableObject {
    static let shared = FirebaseDataService()

    private let logger = Logger(subsystem: "com.rompinforest.firebase", category: "DataService")

    private init() {}

    var currentUserId: String? {
        AuthenticationService.shared.currentUser?.uid
    }

    // MARK: - Session

    func uploadSession(
        participantId: String,
        activityNumber: Int,
        startedAt: Date,
        completedAt: Date?,
        isCompleted: Bool,
        progress: Double
    ) async throws {
        #if canImport(FirebaseFirestore)
        guard let userId = currentUserId else { return }
        let db = Firestore.firestore()
        let sessionId = UUID().uuidString
        let sessionData: [String: Any] = [
            "id": sessionId,
            "ownerId": userId,
            "participantId": participantId,
            "activityNumber": activityNumber,
            "startedAt": Timestamp(date: startedAt),
            "completedAt": completedAt.map { Timestamp(date: $0) } ?? FieldValue.delete(),
            "isCompleted": isCompleted,
            "isSkipped": false,
            "progress": progress,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        let sessionRef = db.collection("users").document(userId).collection("activitySessions").document(sessionId)
        try await sessionRef.setData(sessionData)
        logger.info("Session uploaded to personal: activity \(activityNumber)")

        if let groupCode = GroupService.shared.currentGroupCode {
            let groupSessionData = sessionData
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "sessions", documentId: sessionId, data: groupSessionData)
            logger.info("Session also uploaded to group: \(groupCode)")
        }
        #endif
    }

    // MARK: - Observation

    func uploadObservation(
        participantId: String,
        sessionId: String,
        category: String,
        objectName: String,
        detectedLabel: String?,
        confidence: Double?,
        ocrText: String?,
        imagePath: String?,
        image: UIImage?,
        isConfirmed: Bool,
        isSkipped: Bool
    ) async throws {
        #if canImport(FirebaseFirestore)
        guard let userId = currentUserId else { return }
        let db = Firestore.firestore()
        let obsId = UUID().uuidString

        var imageStoragePath: String?
        var imageDownloadURL: String?
        if let img = image {
            let result = try await FirebaseStorageService.shared.uploadImage(
                image: img, userId: userId, participantId: participantId,
                activityNumber: 1, imageId: obsId
            )
            imageStoragePath = result.storagePath
            imageDownloadURL = result.downloadURL
        }

        let obsData: [String: Any] = [
            "id": obsId,
            "ownerId": userId,
            "participantId": participantId,
            "sessionId": sessionId,
            "activityNumber": 1,
            "category": category,
            "objectName": objectName,
            "detectedLabel": detectedLabel ?? objectName,
            "confidence": confidence ?? 0,
            "ocrText": ocrText ?? "",
            "imageStoragePath": imageStoragePath ?? "",
            "imageDownloadURL": imageDownloadURL ?? "",
            "notes": "",
            "isConfirmed": isConfirmed,
            "isSkipped": isSkipped,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        try await db.collection("users").document(userId).collection("observations").document(obsId).setData(obsData)
        logger.info("Observation uploaded to personal: \(objectName)")

        if let groupCode = GroupService.shared.currentGroupCode {
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "observations", documentId: obsId, data: obsData)
            logger.info("Observation also uploaded to group: \(groupCode)")
        }
        #endif
    }

    // MARK: - Sensory Record

    func uploadSensoryRecord(
        participantId: String,
        sessionId: String,
        stationNumber: Int,
        senseType: String,
        selectedValue: String,
        emotion: String?,
        imagePath: String?,
        image: UIImage?,
        audioPath: String?,
        audioData: Data?,
        isSkipped: Bool
    ) async throws {
        #if canImport(FirebaseFirestore)
        guard let userId = currentUserId else { return }
        let db = Firestore.firestore()
        let recordId = UUID().uuidString

        var imageStoragePath: String?
        var imageDownloadURL: String?
        if let img = image {
            let result = try await FirebaseStorageService.shared.uploadImage(
                image: img, userId: userId, participantId: participantId,
                activityNumber: 2, imageId: recordId
            )
            imageStoragePath = result.storagePath
            imageDownloadURL = result.downloadURL
        }

        var audioStoragePath: String?
        var audioDownloadURL: String?
        if let data = audioData {
            let result = try await FirebaseStorageService.shared.uploadAudio(
                data: data, userId: userId, participantId: participantId, audioId: recordId
            )
            audioStoragePath = result.storagePath
            audioDownloadURL = result.downloadURL
        }

        let recordData: [String: Any] = [
            "id": recordId,
            "ownerId": userId,
            "participantId": participantId,
            "sessionId": sessionId,
            "stationNumber": stationNumber,
            "senseType": senseType,
            "selectedValue": selectedValue,
            "emotion": emotion ?? "",
            "imageStoragePath": imageStoragePath ?? "",
            "imageDownloadURL": imageDownloadURL ?? "",
            "audioStoragePath": audioStoragePath ?? "",
            "audioDownloadURL": audioDownloadURL ?? "",
            "isSkipped": isSkipped,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        try await db.collection("users").document(userId).collection("sensoryRecords").document(recordId).setData(recordData)
        logger.info("Sensory record uploaded to personal: \(senseType)")

        if let groupCode = GroupService.shared.currentGroupCode {
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "sensoryRecords", documentId: recordId, data: recordData)
            logger.info("Sensory record also uploaded to group: \(groupCode)")
        }
        #endif
    }

    // MARK: - Treasure Record

    func uploadTreasureRecord(
        participantId: String,
        sessionId: String,
        itemName: String,
        imagePath: String?,
        image: UIImage?,
        isFound: Bool,
        isSkipped: Bool
    ) async throws {
        #if canImport(FirebaseFirestore)
        guard let userId = currentUserId else { return }
        let db = Firestore.firestore()
        let recordId = UUID().uuidString

        var imageStoragePath: String?
        var imageDownloadURL: String?
        if let img = image {
            let result = try await FirebaseStorageService.shared.uploadImage(
                image: img, userId: userId, participantId: participantId,
                activityNumber: 3, imageId: recordId
            )
            imageStoragePath = result.storagePath
            imageDownloadURL = result.downloadURL
        }

        let recordData: [String: Any] = [
            "id": recordId,
            "ownerId": userId,
            "participantId": participantId,
            "sessionId": sessionId,
            "itemName": itemName,
            "imageStoragePath": imageStoragePath ?? "",
            "imageDownloadURL": imageDownloadURL ?? "",
            "isFound": isFound,
            "isSkipped": isSkipped,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        try await db.collection("users").document(userId).collection("treasureRecords").document(recordId).setData(recordData)
        logger.info("Treasure record uploaded to personal: \(itemName)")

        if let groupCode = GroupService.shared.currentGroupCode {
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "treasureRecords", documentId: recordId, data: recordData)
            logger.info("Treasure record also uploaded to group: \(groupCode)")
        }
        #endif
    }

    // MARK: - Artwork Record

    func uploadArtworkRecord(
        participantId: String,
        sessionId: String,
        title: String,
        artworkImage: UIImage?,
        artworkImagePath: String?,
        sourceImageIds: [String],
        artworkType: String
    ) async throws {
        #if canImport(FirebaseFirestore)
        guard let userId = currentUserId else { return }
        let db = Firestore.firestore()
        let recordId = UUID().uuidString

        var artworkStoragePath: String?
        var artworkDownloadURL: String?
        if let img = artworkImage {
            let result = try await FirebaseStorageService.shared.uploadImage(
                image: img, userId: userId, participantId: participantId,
                activityNumber: 4, imageId: recordId
            )
            artworkStoragePath = result.storagePath
            artworkDownloadURL = result.downloadURL
        }

        let recordData: [String: Any] = [
            "id": recordId,
            "ownerId": userId,
            "participantId": participantId,
            "sessionId": sessionId,
            "title": title,
            "artworkStoragePath": artworkStoragePath ?? artworkImagePath ?? "",
            "artworkDownloadURL": artworkDownloadURL ?? "",
            "sourceImageIds": sourceImageIds,
            "artworkType": artworkType,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        try await db.collection("users").document(userId).collection("artworks").document(recordId).setData(recordData)
        logger.info("Artwork uploaded to personal: \(title)")

        if let groupCode = GroupService.shared.currentGroupCode {
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "artworks", documentId: recordId, data: recordData)
            logger.info("Artwork also uploaded to group: \(groupCode)")
        }
        #endif
    }

    // MARK: - Discovery (Camera View)

    func uploadDiscovery(
        objectName: String,
        category: String,
        image: UIImage
    ) async throws -> (storagePath: String, downloadURL: String) {
        #if canImport(FirebaseFirestore) && canImport(FirebaseStorage)
        guard let userId = currentUserId else {
            throw FirebaseDataServiceError.notLoggedIn
        }
        let imageId = UUID().uuidString
        let result = try await FirebaseStorageService.shared.uploadImage(
            image: image, userId: userId, participantId: userId,
            activityNumber: 1, imageId: imageId
        )

        let db = Firestore.firestore()
        let discoveryData: [String: Any] = [
            "id": imageId,
            "userId": userId,
            "activityNumber": 1,
            "category": category,
            "objectName": objectName,
            "imageStoragePath": result.storagePath,
            "imageDownloadURL": result.downloadURL,
            "isConfirmed": false,
            "isSkipped": false,
            "uploadStatus": "complete",
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        try await db.collection("users").document(userId).collection("discoveries").document(imageId).setData(discoveryData)
        logger.info("Discovery uploaded to personal: \(objectName)")

        if let groupCode = GroupService.shared.currentGroupCode {
            try? await GroupService.shared.uploadToGroup(code: groupCode, collection: "discoveries", documentId: imageId, data: discoveryData)
            logger.info("Discovery also uploaded to group: \(groupCode)")
        }
        return (result.storagePath, result.downloadURL)
        #else
        throw FirebaseDataServiceError.notConfigured
        #endif
    }

    // MARK: - Fetch for Facilitator

    func fetchAllSessions(for ownerId: String) async throws -> [FSSession] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("activitySessions")
            .order(by: "startedAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSSession.self) }
        #else
        return []
        #endif
    }

    func fetchAllObservations(for ownerId: String) async throws -> [FSObservation] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("observations")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSObservation.self) }
        #else
        return []
        #endif
    }

    func fetchAllSensoryRecords(for ownerId: String) async throws -> [FSSensoryRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("sensoryRecords")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSSensoryRecord.self) }
        #else
        return []
        #endif
    }

    func fetchAllTreasureRecords(for ownerId: String) async throws -> [FSTreasureRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("treasureRecords")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSTreasureRecord.self) }
        #else
        return []
        #endif
    }

    func fetchAllArtworks(for ownerId: String) async throws -> [FSArtworkRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("artworks")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSArtworkRecord.self) }
        #else
        return []
        #endif
    }

    func fetchAllDiscoveries(for ownerId: String) async throws -> [[String: Any]] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("discoveries")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return snapshot.documents.map { $0.data() }
        #else
        return []
        #endif
    }

    func fetchParticipants(for ownerId: String) async throws -> [FSParticipant] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("users").document(ownerId).collection("participants")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSParticipant.self) }
        #else
        return []
        #endif
    }

    func loadImageFromURL(_ urlString: String) async -> UIImage? {
        guard let url = URL(string: urlString) else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return UIImage(data: data)
        } catch {
            return nil
        }
    }
}

enum FirebaseDataServiceError: LocalizedError {
    case notLoggedIn
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .notLoggedIn: return "Sila log masuk."
        case .notConfigured: return "Firebase belum dikonfigurasikan."
        }
    }
}
