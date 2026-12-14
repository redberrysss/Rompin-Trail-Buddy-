import SwiftUI
import OSLog

#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

enum AuthState {
    case loading
    case authenticated
    case unauthenticated
}

@Observable
final class AuthenticationViewModel {
    private let authService = AuthenticationService.shared
    private let logger = Logger(subsystem: "com.rompinforest.auth", category: "AuthViewModel")

    var authState: AuthState = .loading
    var currentUserID: String?
    var currentUserName: String?
    var currentUserEmail: String?

    var userRole: String = "pelajar"
    var selectedRole: String = "pelajar"

    var participantID: UUID {
        if let stored = UserDefaults.standard.string(forKey: "participantID"),
           let uuid = UUID(uuidString: stored) {
            return uuid
        }
        let uuid = UUID()
        UserDefaults.standard.set(uuid.uuidString, forKey: "participantID")
        return uuid
    }

    var email = ""
    var password = ""
    var confirmPassword = ""
    var fullName = ""
    var agreeToPrivacy = false
    var pendingGroupCode = ""

    var isLoading = false
    var errorMessage: String?

    private var authStateHandler: Any?
    private var isSigningIn = false

    static func normalizeRole(_ role: String) -> String {
        let cleaned = role
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        switch cleaned {
        case "fasilitator", "facilitator",
             "fasilitatoruser", "facilitatoruser":
            return "fasilitator"
        case "pelajar", "student", "pelajaruser", "studentuser":
            return "pelajar"
        default:
            return ""
        }
    }

    init() {
        #if canImport(FirebaseAuth)
        authStateHandler = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            if let user {
                let wasLoading = self.authState == .loading
                self.currentUserID = user.uid
                self.currentUserName = user.displayName
                self.currentUserEmail = user.email

                if wasLoading {
                    Task {
                        await self.fetchRole(isInitialLoad: true)
                        if self.authState == .loading {
                            self.authState = .authenticated
                        }
                        if let uid = self.currentUserID, GroupService.shared.currentGroupCode == nil {
                            await GroupService.shared.restoreGroupForUser(userId: uid)
                        }
                    }
                }
            } else {
                self.clearAuthState()
            }
        }
        #else
        self.authState = .unauthenticated
        #endif
    }

    func fetchRole(isInitialLoad: Bool = false) async {
        guard let uid = currentUserID else {
            print("[AuthVM] fetchRole called with nil currentUserID")
            if isInitialLoad {
                print("[AuthVM] Initial load: no UID, signing out stale session")
                try? authService.signOut()
            }
            authState = .unauthenticated
            return
        }

        print("========== FETCH ROLE ==========")
        print("isInitialLoad:", isInitialLoad)
        print("UID:", uid)

        do {
            if let rawRole = try await authService.fetchUserRole(uid: uid) {
                let normalized = Self.normalizeRole(rawRole)
                print("Raw role: '\(rawRole)'")
                print("Normalized role: '\(normalized)'")
                userRole = normalized

                if normalized.isEmpty {
                    print("WARNING: normalizeRole returned empty for '\(rawRole)'")
                    logger.warning("Unrecognized role value '\(rawRole)' for user \(uid)")
                    if isInitialLoad {
                        print("Initial load: role unparseable, signing out stale session")
                        try? authService.signOut()
                        clearAuthState()
                    } else {
                        errorMessage = "Peranan akaun tidak sah. Sila hubungi pentadbir."
                        authState = .unauthenticated
                    }
                } else {
                    logger.info("Fetched role: raw='\(rawRole)' normalized='\(normalized)'")
                    print("Role fetched successfully: '\(normalized)'")
                }
            } else {
                print("ERROR: No profile found in Firestore for UID: \(uid)")
                logger.warning("No role found in Firestore for user \(uid)")
                if isInitialLoad {
                    print("Initial load: no profile, signing out stale session")
                    try? authService.signOut()
                    clearAuthState()
                } else {
                    errorMessage = "Maklumat akaun tidak dijumpai dalam pangkalan data. Sila hubungi pentadbir."
                    authState = .unauthenticated
                }
            }
        } catch {
            let nsError = error as NSError
            print("ERROR: fetchUserRole threw exception")
            print("Error domain:", nsError.domain)
            print("Error code:", nsError.code)
            print("Error description:", nsError.localizedDescription)
            logger.error("Failed to fetch role: \(error.localizedDescription)")

            if isInitialLoad {
                print("Initial load: Firestore error, signing out stale session")
                try? authService.signOut()
                clearAuthState()
            } else {
                if nsError.domain == "FIRFirestoreErrorDomain" || nsError.domain == "com.google.firestore" {
                    if nsError.code == 7 {
                        errorMessage = "Akses ke maklumat akaun ditolak oleh Firebase. Sila semak peraturan pangkalan data."
                    } else if nsError.code == 14 {
                        errorMessage = "Sambungan internet bermasalah. Sila cuba lagi."
                    } else {
                        errorMessage = "Gagal mendapatkan peranan pengguna."
                    }
                } else {
                    errorMessage = "Gagal mendapatkan peranan pengguna."
                }
                authState = .unauthenticated
            }
        }
        print("=================================")
    }

    func signIn() async {
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Sila masukkan e-mel."
            return
        }
        guard !password.isEmpty else {
            errorMessage = "Sila masukkan kata laluan."
            return
        }

        let intendedRole = selectedRole

        isLoading = true
        errorMessage = nil
        isSigningIn = true

        print("========== LOGIN START ==========")
        print("Selected role before auth:", intendedRole)
        print("Email used:", email)
        print("Firebase project ID:", FirebaseApp.app()?.options.projectID ?? "nil")

        do {
            let authResult = try await authService.signIn(email: email, password: password)

            print("Firebase Auth success: true")
            #if canImport(FirebaseAuth)
            print("Authenticated UID:", authResult.uid)
            print("Authenticated email:", authResult.email ?? "nil")
            #endif

            var waited = 0
            while currentUserID == nil && waited < 20 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                waited += 1
            }

            print("currentUserID after wait:", currentUserID ?? "nil")

            guard currentUserID != nil else {
                print("ERROR: currentUserID still nil after sign-in")
                try? authService.signOut()
                errorMessage = "Gagal mengesahkan identiti pengguna."
                isLoading = false
                isSigningIn = false
                authState = .unauthenticated
                print("===================================")
                return
            }

            await fetchRole(isInitialLoad: false)

            let afterUserRole = userRole
            let afterError = errorMessage
            print("After fetchRole: userRole='\(afterUserRole)' intendedRole='\(intendedRole)' errorMessage='\(afterError ?? "nil")'")

            if errorMessage != nil {
                print("LOGIN FAILED: profile error — signing out Firebase Auth")
                try? authService.signOut()
                currentUserID = nil
                currentUserName = nil
                currentUserEmail = nil
                userRole = "pelajar"
                authState = .unauthenticated
                isLoading = false
                isSigningIn = false
                print("===================================")
                return
            }

            let normalizedIntended = Self.normalizeRole(intendedRole)
            let normalizedUser = Self.normalizeRole(userRole)

            print("normalizedIntended='\(normalizedIntended)'")
            print("normalizedUser='\(normalizedUser)'")
            print("Roles match:", normalizedUser == normalizedIntended)

            guard normalizedUser == normalizedIntended else {
                try? authService.signOut()
                currentUserID = nil
                currentUserName = nil
                currentUserEmail = nil
                userRole = "pelajar"
                authState = .unauthenticated

                if normalizedUser == "fasilitator" {
                    errorMessage = "Akaun ini didaftarkan sebagai fasilitator. Sila log masuk melalui bahagian fasilitator."
                } else if normalizedUser == "pelajar" {
                    errorMessage = "Akaun ini didaftarkan sebagai pelajar. Sila log masuk melalui bahagian pelajar."
                } else {
                    errorMessage = "Peranan akaun tidak sah. Sila hubungi pentadbir."
                }
                print("LOGIN FAILED: Role mismatch intended='\(normalizedIntended)' actual='\(normalizedUser)'")
                isLoading = false
                isSigningIn = false
                print("===================================")
                return
            }

            print("LOGIN SUCCESS: Role match! Setting selectedRole=\(normalizedUser)")
            selectedRole = normalizedUser
            clearForm()

            if GroupService.shared.currentGroupCode == nil, let uid = currentUserID {
                await GroupService.shared.restoreGroupForUser(userId: uid)
            }

            authState = .authenticated
            print("Navigation destination: dashboard")
            print("===================================")
        } catch {
            let mappedError = authService.mapFirebaseError(error)
            print("LOGIN FAILED: Firebase auth error:", mappedError)
            errorMessage = mappedError
            authState = .unauthenticated
            print("===================================")
        }
        isLoading = false
        isSigningIn = false
    }

    func register() async {
        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Sila masukkan nama penuh."
            return
        }
        guard isValidEmail(email) else {
            errorMessage = "Alamat e-mel tidak sah."
            return
        }
        guard password.count >= 6 else {
            errorMessage = "Kata laluan mesti sekurang-kurangnya 6 aksara."
            return
        }
        guard password == confirmPassword else {
            errorMessage = "Kata laluan tidak sepadan."
            return
        }
        guard agreeToPrivacy else {
            errorMessage = "Sila setuju dengan penyimpanan data aktiviti."
            return
        }

        isLoading = true
        errorMessage = nil
        isSigningIn = true

        let normalizedSelected = Self.normalizeRole(selectedRole)
        print("========== REGISTER START ==========")
        print("Selected role:", selectedRole, "→ normalized:", normalizedSelected)
        print("Email:", email)
        print("Full name:", fullName)
        print("Firebase project ID:", FirebaseApp.app()?.options.projectID ?? "nil")

        do {
            let authResult = try await authService.register(
                fullName: fullName,
                email: email,
                password: password,
                role: normalizedSelected
            )

            print("Firebase Auth create user success: true")
            #if canImport(FirebaseAuth)
            print("New UID:", authResult.uid)
            print("New email:", authResult.email ?? "nil")
            #endif

            var waited = 0
            while currentUserID == nil && waited < 20 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                waited += 1
            }
            print("currentUserID after wait:", currentUserID ?? "nil")

            try? await Task.sleep(nanoseconds: 500_000_000)

            if let uid = currentUserID {
                print("Verifying profile at users/\(uid)")
                if let savedRole = try? await authService.fetchUserRole(uid: uid) {
                    let regNormalized = Self.normalizeRole(savedRole)
                    userRole = regNormalized
                    print("Profile verified — role: '\(savedRole)' normalized='\(regNormalized)'")
                } else {
                    print("WARNING: Profile not found after registration, writing fallback")
                    userRole = normalizedSelected
                }
            } else {
                print("WARNING: currentUserID nil after registration, using selected role")
                userRole = normalizedSelected
            }

            clearForm()
            if currentUserID != nil {
                selectedRole = userRole
                print("REGISTER SUCCESS: setting selectedRole=\(userRole), authState=.authenticated")

                if !pendingGroupCode.isEmpty, userRole == "pelajar" {
                    let code = pendingGroupCode.uppercased().trimmingCharacters(in: .whitespaces)
                    do {
                        try await GroupService.shared.joinGroup(
                            code: code,
                            userId: currentUserID!,
                            userName: fullName
                        )
                        print("Joined group \(code) after registration")
                    } catch {
                        print("Failed to join group after registration: \(error.localizedDescription)")
                    }
                    pendingGroupCode = ""
                }

                authState = .authenticated
            } else {
                print("REGISTER FAILED: currentUserID is nil")
                errorMessage = "Pendaftaran gagal. Sila cuba lagi."
            }
            print("=====================================")
        } catch {
            let mappedError = authService.mapFirebaseError(error)
            print("REGISTER FAILED:", mappedError)
            errorMessage = mappedError
        }
        isLoading = false
        isSigningIn = false
    }

    func signOut() {
        errorMessage = nil
        do {
            try authService.signOut()
            clearAuthState()
            clearForm()
            print("[AuthVM] User signed out")
            logger.info("User signed out successfully")
        } catch {
            errorMessage = authService.mapFirebaseError(error)
            logger.error("Sign out failed: \(error.localizedDescription)")
        }
    }

    func resetPassword() async {
        guard isValidEmail(email) else {
            errorMessage = "Sila masukkan alamat e-mel yang sah."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            try await authService.resetPassword(email: email)
            errorMessage = "E-mel set semula kata laluan telah dihantar."
        } catch {
            errorMessage = authService.mapFirebaseError(error)
        }
        isLoading = false
    }

    func deleteAccount() async {
        isLoading = true
        errorMessage = nil
        do {
            try await authService.deleteAccount()
            clearAuthState()
        } catch {
            errorMessage = authService.mapFirebaseError(error)
        }
        isLoading = false
    }

    private func clearAuthState() {
        currentUserID = nil
        currentUserName = nil
        currentUserEmail = nil
        userRole = "pelajar"
        errorMessage = nil
        pendingGroupCode = ""
        GroupService.shared.leaveGroup()
        authState = .unauthenticated
    }

    private func clearForm() {
        email = ""
        password = ""
        confirmPassword = ""
        fullName = ""
        agreeToPrivacy = false
        pendingGroupCode = ""
    }

    private func isValidEmail(_ email: String) -> Bool {
        let regex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: email)
    }

    deinit {
        #if canImport(FirebaseAuth)
        if let handler = authStateHandler as? NSObjectProtocol {
            Auth.auth().removeStateDidChangeListener(handler)
        }
        #endif
    }
}
