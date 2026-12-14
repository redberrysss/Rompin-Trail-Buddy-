import Foundation
import OSLog

#if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
import FirebaseAuth
import FirebaseFirestore

final class AuthenticationService {
    static let shared = AuthenticationService()
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    private let logger = Logger(subsystem: "com.rompinforest.auth", category: "AuthService")

    private init() {}

    var currentUser: User? { auth.currentUser }
    var isSignedIn: Bool { auth.currentUser != nil }

    func signIn(email: String, password: String) async throws -> User {
        let result = try await auth.signIn(withEmail: email, password: password)
        return result.user
    }

    func register(fullName: String, email: String, password: String, role: String = "participant") async throws -> User {
        let result = try await auth.createUser(withEmail: email, password: password)
        let user = result.user

        let changeRequest = user.createProfileChangeRequest()
        changeRequest.displayName = fullName
        try await changeRequest.commitChanges()

        let userDoc: [String: Any] = [
            "fullName": fullName,
            "email": email,
            "role": role,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        try await db.collection("users").document(user.uid).setData(userDoc)

        return user
    }

    func fetchUserRole(uid: String) async throws -> String? {
        print("========== PROFILE READ ==========")
        print("Firestore path: users/\(uid)")

        let doc = try await db.collection("users").document(uid).getDocument()

        print("Document exists:", doc.exists)

        guard doc.exists, let data = doc.data() else {
            print("Profile document MISSING or EMPTY for UID: \(uid)")
            print("===================================")
            return nil
        }

        let allKeys = data.keys.sorted()
        print("All document keys:", allKeys)
        print("Complete profile data:")
        for key in allKeys {
            let value = data[key] ?? "nil"
            let valueType = String(describing: type(of: value))
            print("  \(key): \(value) (type: \(valueType))")
        }

        if let raw = data["role"] {
            let rawStr = String(describing: raw)
            let roleType = String(describing: type(of: raw))
            print("Raw 'role' value: '\(rawStr)' type: \(roleType)")
        } else {
            print("No 'role' field found at top level")
        }

        let possibleKeys = [
            "role", "userRole", "user_type", "userType",
            "accountType", "jenisPengguna", "peranan", "type"
        ]

        if let profile = data["profile"] as? [String: Any] {
            let profileKeys = profile.keys.sorted().joined(separator: ", ")
            print("Found nested 'profile' with keys: \(profileKeys)")
            for key in possibleKeys {
                if let value = profile[key] as? String, !value.isEmpty {
                    print("Found role in profile.\(key): '\(value)'")
                    print("===================================")
                    return value
                }
            }
        }

        if let account = data["account"] as? [String: Any] {
            let accountKeys = account.keys.sorted().joined(separator: ", ")
            print("Found nested 'account' with keys: \(accountKeys)")
            for key in possibleKeys {
                if let value = account[key] as? String, !value.isEmpty {
                    print("Found role in account.\(key): '\(value)'")
                    print("===================================")
                    return value
                }
            }
        }

        for key in possibleKeys {
            if let value = data[key] as? String, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                print("Found role at top-level key '\(key)': '\(value)'")
                print("===================================")
                return value
            }
        }

        print("No role value found in any known key for UID: \(uid)")
        print("===================================")
        return nil
    }

    func signOut() throws { try auth.signOut() }

    func resetPassword(email: String) async throws {
        try await auth.sendPasswordReset(withEmail: email)
    }

    func deleteAccount() async throws {
        guard let user = auth.currentUser else { return }
        let uid = user.uid
        try await deleteUserData(uid: uid)
        try await user.delete()
    }

    private func deleteUserData(uid: String) async throws {
        let subcollections = [
            "participants", "activitySessions", "observations",
            "sensoryRecords", "treasureRecords", "artworks"
        ]
        for sub in subcollections {
            let snapshot = try await db.collection("users").document(uid).collection(sub).getDocuments()
            for doc in snapshot.documents {
                try await doc.reference.delete()
            }
        }
        try await db.collection("users").document(uid).delete()
    }

    func mapFirebaseError(_ error: Error) -> String {
        let nsError = error as NSError
        print("========== FIREBASE ERROR ==========")
        print("Error domain:", nsError.domain)
        print("Error code:", nsError.code)
        print("Error description:", nsError.localizedDescription)
        print("=====================================")

        if nsError.domain == "FIRFirestoreErrorDomain" || nsError.domain == "com.google.firestore" {
            switch nsError.code {
            case 7: return "Akses ke maklumat akaun ditolak oleh Firebase. Sila semak peraturan pangkalan data."
            case 5: return "Maklumat akaun tidak dijumpai dalam pangkalan data."
            case 14: return "Sambungan internet bermasalah. Sila cuba lagi."
            default: return "Firebase Firestore error (code: \(nsError.code))."
            }
        }

        switch nsError.code {
        case AuthErrorCode.invalidEmail.rawValue: return "Alamat e-mel tidak sah."
        case AuthErrorCode.wrongPassword.rawValue: return "Kata laluan tidak betul."
        case AuthErrorCode.userNotFound.rawValue: return "Akaun tidak dijumpai."
        case AuthErrorCode.emailAlreadyInUse.rawValue: return "Alamat e-mel ini telah didaftarkan."
        case AuthErrorCode.weakPassword.rawValue: return "Kata laluan terlalu lemah."
        case AuthErrorCode.networkError.rawValue: return "Sambungan internet tidak tersedia."
        case AuthErrorCode.tooManyRequests.rawValue: return "Terlalu banyak percubaan. Sila tunggu sebentar."
        case AuthErrorCode.userDisabled.rawValue: return "Akaun ini telah dilumpuhkan."
        default: return "Tidak berjaya. Sila cuba lagi."
        }
    }
}
#else
final class AuthenticationService {
    static let shared = AuthenticationService()
    private let logger = Logger(subsystem: "com.rompinforest.auth", category: "AuthService")
    private init() {}

    var isSignedIn: Bool { false }
    var currentUserID: String? { nil }
    var currentUserName: String? { nil }
    var currentUserEmail: String? { nil }

    func signIn(email: String, password: String) async throws -> Never {
        throw AuthError.notConfigured
    }

    func register(fullName: String, email: String, password: String, role: String = "participant") async throws -> Never {
        throw AuthError.notConfigured
    }

    func fetchUserRole(uid: String) async throws -> String? { return nil }

    func signOut() throws {
        throw AuthError.notConfigured
    }

    func resetPassword(email: String) async throws {
        throw AuthError.notConfigured
    }

    func deleteAccount() async throws {
        throw AuthError.notConfigured
    }

    func mapFirebaseError(_ error: Error) -> String {
        "Firebase belum dikonfigurasikan."
    }
}

enum AuthError: LocalizedError {
    case notConfigured
    var errorDescription: String? {
        "Firebase belum dikonfigurasikan. Sila tambah GoogleService-Info.plist."
    }
}
#endif
