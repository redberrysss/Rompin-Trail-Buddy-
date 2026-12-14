import SwiftUI
import SwiftData

struct RootView: View {
    @State private var authVM = AuthenticationViewModel()
    @State private var selectedRole: String?

    var body: some View {
        Group {
            if let role = selectedRole {
                authContent(for: role)
                    .environment(authVM)
            } else {
                RoleSelectionView { role in
                    print("========== ROLE SELECTED ==========")
                    print("Raw role:", role)
                    selectedRole = role
                    authVM.selectedRole = AuthenticationViewModel.normalizeRole(role)
                    authVM.errorMessage = nil
                    print("Normalized selectedRole:", authVM.selectedRole)
                    print("====================================")
                }
            }
        }
        .onChange(of: authVM.authState) { _, newState in
            print("========== AUTH STATE CHANGE ==========")
            print("New state:", String(describing: newState))
            if newState == .unauthenticated {
                selectedRole = nil
                print("Unauthenticated → showing RoleSelectionView")
            }
            print("=======================================")
        }
    }

    @ViewBuilder
    private func authContent(for role: String) -> some View {
        let normalized = AuthenticationViewModel.normalizeRole(authVM.userRole)

        switch authVM.authState {
        case .loading:
            loadingView
        case .authenticated:
            mainAppView(for: role)
        case .unauthenticated:
            LoginView(authVM: authVM)
        }
    }

    private var loadingView: some View {
        ZStack {
            AppTheme.creamBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(AppTheme.forestGreen)
                Text("Memuatkan...")
                    .font(AppTheme.bodyFont)
                    .foregroundColor(AppTheme.darkGreen)
            }
        }
    }

    @ViewBuilder
    private func mainAppView(for role: String) -> some View {
        let normalized = AuthenticationViewModel.normalizeRole(authVM.userRole)
        if normalized == "fasilitator" {
            MainTabView(participantID: nil, participantName: nil)
        } else {
            MainTabView(participantID: authVM.participantID, participantName: authVM.currentUserName ?? "Peserta")
        }
    }
}
