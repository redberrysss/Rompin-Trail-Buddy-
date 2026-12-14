import Foundation
import OSLog

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class GroupService {
    static let shared = GroupService()
    private let logger = Logger(subsystem: "com.rompinforest.group", category: "GroupService")
    private let groupCodeKey = "groupCode"

    private init() {}

    var currentGroupCode: String? {
        get { UserDefaults.standard.string(forKey: groupCodeKey) }
        set {
            if let code = newValue {
                UserDefaults.standard.set(code, forKey: groupCodeKey)
            } else {
                UserDefaults.standard.removeObject(forKey: groupCodeKey)
            }
        }
    }

    func generateGroupCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }

    func createGroup(facilitatorId: String, facilitatorName: String) async throws -> String {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let code = generateGroupCode()

        let groupRef = db.collection("groups").document(code)
        let groupData: [String: Any] = [
            "code": code,
            "facilitatorId": facilitatorId,
            "facilitatorName": facilitatorName,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        try await groupRef.setData(groupData)

        let memberRef = groupRef.collection("members").document(facilitatorId)
        try await memberRef.setData([
            "userId": facilitatorId,
            "name": facilitatorName,
            "role": "facilitator",
            "joinedAt": FieldValue.serverTimestamp()
        ])

        currentGroupCode = code
        logger.info("Group created: \(code)")
        return code
        #else
        throw GroupServiceError.notConfigured
        #endif
    }

    func joinGroup(code: String, userId: String, userName: String) async throws {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let groupRef = db.collection("groups").document(code)

        let doc = try await groupRef.getDocument()
        guard doc.exists else {
            throw GroupServiceError.groupNotFound
        }

        let memberRef = groupRef.collection("members").document(userId)
        try await memberRef.setData([
            "userId": userId,
            "name": userName,
            "role": "participant",
            "joinedAt": FieldValue.serverTimestamp()
        ])

        currentGroupCode = code
        logger.info("Joined group: \(code)")
        #else
        throw GroupServiceError.notConfigured
        #endif
    }

    func leaveGroup() {
        currentGroupCode = nil
        logger.info("Left group")
    }

    func restoreGroupForUser(userId: String) async {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        do {
            let snapshot = try await db.collectionGroup("members")
                .whereField("userId", isEqualTo: userId)
                .limit(to: 1)
                .getDocuments()
            if let doc = snapshot.documents.first {
                let groupCode = doc.reference.parent.parent?.documentID
                if let code = groupCode {
                    currentGroupCode = code
                    logger.info("Restored group \(code) for user \(userId)")
                }
            }
        } catch {
            logger.warning("Failed to restore group for user: \(error.localizedDescription)")
        }
        #endif
    }

    func getGroupInfo(code: String) async throws -> [String: Any] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let doc = try await db.collection("groups").document(code).getDocument()
        guard let data = doc.data() else {
            throw GroupServiceError.groupNotFound
        }
        return data
        #else
        throw GroupServiceError.notConfigured
        #endif
    }

    func getGroupMembers(code: String) async throws -> [[String: Any]] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("members").getDocuments()
        return snapshot.documents.map { $0.data() }
        #else
        return []
        #endif
    }

    func uploadToGroup(
        code: String,
        collection: String,
        documentId: String,
        data: [String: Any]
    ) async throws {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        try await db.collection("groups").document(code).collection(collection).document(documentId).setData(data)
        logger.info("Uploaded to group \(code)/\(collection)")
        #endif
    }

    func fetchGroupSessions(code: String) async throws -> [FSSession] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("sessions")
            .order(by: "startedAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSSession.self) }
        #else
        return []
        #endif
    }

    func fetchGroupObservations(code: String) async throws -> [FSObservation] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("observations")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSObservation.self) }
        #else
        return []
        #endif
    }

    func fetchGroupSensoryRecords(code: String) async throws -> [FSSensoryRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("sensoryRecords")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSSensoryRecord.self) }
        #else
        return []
        #endif
    }

    func fetchGroupTreasureRecords(code: String) async throws -> [FSTreasureRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("treasureRecords")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSTreasureRecord.self) }
        #else
        return []
        #endif
    }

    func fetchGroupArtworks(code: String) async throws -> [FSArtworkRecord] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("artworks")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSArtworkRecord.self) }
        #else
        return []
        #endif
    }

    func uploadParticipantToGroup(
        code: String,
        participantId: String,
        ownerId: String,
        name: String
    ) async {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let data: [String: Any] = [
            "id": participantId,
            "ownerId": ownerId,
            "name": name,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        try? await db.collection("groups").document(code).collection("participants").document(participantId).setData(data)
        logger.info("Participant uploaded to group \(code)")
        #endif
    }

    func fetchGroupParticipants(code: String) async throws -> [FSParticipant] {
        #if canImport(FirebaseFirestore)
        let db = Firestore.firestore()
        let snapshot = try await db.collection("groups").document(code).collection("participants")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FSParticipant.self) }
        #else
        return []
        #endif
    }
}

enum GroupServiceError: LocalizedError {
    case notConfigured
    case groupNotFound
    case alreadyInGroup

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Firebase belum dikonfigurasikan."
        case .groupNotFound: return "Kumpulan tidak dijumpai. Pastikan kod kumpulan betul."
        case .alreadyInGroup: return "Anda sudah berada dalam kumpulan."
        }
    }
}
