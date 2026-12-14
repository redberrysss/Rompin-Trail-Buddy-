import SwiftUI

struct AccountView: View {
    @Environment(AuthenticationViewModel.self) private var authVM
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteConfirmation = false
    @State private var showPasswordReset = false
    @State private var resetEmailSent = false
    @State private var showLogoutConfirmation = false
    @State private var showJoinGroup = false
    @State private var groupCodeInput = ""
    @State private var isJoiningGroup = false
    @State private var groupError: String?
    @State private var groupSuccess: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 10)

                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.lightGreen.opacity(0.3))
                                .frame(width: 72, height: 72)
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 36))
                                .foregroundColor(AppTheme.forestGreen)
                        }

                        Text(authVM.currentUserName ?? "Peserta")
                            .font(AppTheme.titleFont)
                            .foregroundColor(AppTheme.darkGreen)

                        Text(authVM.currentUserEmail ?? "")
                            .font(AppTheme.captionFont)
                            .foregroundColor(AppTheme.secondaryText)
                    }

                    // Group Section
                    groupSection

                    VStack(spacing: 0) {
                        AccountButton(
                            icon: "arrow.right.square",
                            title: "Log Keluar",
                            color: .orange,
                            action: { showLogoutConfirmation = true }
                        )

                        Divider().padding(.leading, 50)

                        AccountButton(
                            icon: "lock.rotation",
                            title: "Tukar Kata Laluan",
                            color: AppTheme.forestGreen,
                            action: { showPasswordReset = true }
                        )
                        .alert("E-mel Set Semula", isPresented: $showPasswordReset) {
                            Button("Hantar") {
                                Task {
                                    await authVM.resetPassword()
                                    resetEmailSent = true
                                }
                            }
                            Button("Batal", role: .cancel) {}
                        } message: {
                            Text("Hantar pautan set semula kata laluan ke \(authVM.currentUserEmail ?? "")?")
                        }

                        Divider().padding(.leading, 50)

                        AccountButton(
                            icon: "trash.circle",
                            title: "Padam Akaun",
                            color: .red,
                            action: { showDeleteConfirmation = true }
                        )
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.cardBackground)
                            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
                    )
                    .padding(.horizontal, 24)

                    if resetEmailSent {
                        Text("E-mel set semula telah dihantar.")
                            .font(AppTheme.captionFont)
                            .foregroundColor(.green)
                    }

                    if let error = authVM.errorMessage {
                        Text(error)
                            .font(AppTheme.captionFont)
                            .foregroundColor(.red)
                            .padding(.horizontal, 24)
                    }
                }
                .padding(.vertical, 20)
            }
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Tutup") { dismiss() }
                        .foregroundColor(AppTheme.forestGreen)
                }
            }
            .alert("Log Keluar", isPresented: $showLogoutConfirmation) {
                Button("Log Keluar", role: .destructive) {
                    authVM.signOut()
                    dismiss()
                }
                Button("Batal", role: .cancel) {}
            } message: {
                Text("Anda akan log keluar dari aplikasi.")
            }
            .alert("Padam Akaun", isPresented: $showDeleteConfirmation) {
                Button("Padam", role: .destructive) {
                    Task { await authVM.deleteAccount() }
                }
                Button("Batal", role: .cancel) {}
            } message: {
                Text("Semua data akan dipadamkan secara kekal. Tindakan ini tidak boleh dibatalkan.")
            }
            .sheet(isPresented: $showJoinGroup) {
                joinGroupSheet
            }
        }
    }

    private var groupSection: some View {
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

            if groupCode != nil {
                Text("Data anda akan disync dengan fasilitator.")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Masukkan kod kumpulan dari fasilitator untuk sync data.")
                    .font(AppTheme.captionFont)
                    .foregroundColor(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    showJoinGroup = true
                } label: {
                    Label("Sertai Kumpulan", systemImage: "plus.circle.fill")
                        .font(AppTheme.subheadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.forestGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            if let msg = groupSuccess {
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
        .padding(.horizontal, 24)
    }

    private var joinGroupSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "person.3.sequence.fill")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.forestGreen)

                    Text("Sertai Kumpulan")
                        .font(AppTheme.titleFont)
                        .foregroundColor(AppTheme.darkGreen)

                    Text("Masukkan kod kumpulan dari fasilitator anda.")
                        .font(AppTheme.bodyFont)
                        .foregroundColor(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                VStack(spacing: 16) {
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
                            Task { await joinGroup() }
                        } label: {
                            if isJoiningGroup {
                                ProgressView()
                                    .tint(AppTheme.forestGreen)
                            } else {
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(groupCodeInput.count >= 6 ? AppTheme.forestGreen : AppTheme.dividerColor)
                            }
                        }
                        .disabled(groupCodeInput.count < 6 || isJoiningGroup)
                    }
                }

                if let error = groupError {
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
                    Button("Tutup") { showJoinGroup = false }
                        .foregroundColor(AppTheme.forestGreen)
                }
            }
        }
    }

    private func joinGroup() async {
        guard let userId = authVM.currentUserID else { return }
        guard let userName = authVM.currentUserName else { return }
        let code = groupCodeInput.uppercased().trimmingCharacters(in: .whitespaces)
        guard code.count >= 6 else {
            groupError = "Kod kumpulan mesti sekurang-kurangnya 6 aksara."
            return
        }
        groupError = nil
        isJoiningGroup = true
        do {
            try await GroupService.shared.joinGroup(code: code, userId: userId, userName: userName)
            groupSuccess = "Berjaya sertai kumpulan \(code)!"
            showJoinGroup = false
            groupCodeInput = ""
        } catch {
            groupError = "Gagal sertai kumpulan: \(error.localizedDescription)"
        }
        isJoiningGroup = false
    }
}

struct AccountButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.1))
                    .clipShape(Circle())

                Text(title)
                    .font(AppTheme.bodyFont)
                    .foregroundColor(AppTheme.darkGreen)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(AppTheme.secondaryText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}
