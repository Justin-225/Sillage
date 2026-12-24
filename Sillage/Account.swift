import SwiftData
import Foundation
import SwiftUI
import Combine
import FirebaseCore
import FirebaseAuth

@MainActor
final class AccountSession: ObservableObject {
    @Published private(set) var uid: String?
    @Published private(set) var email: String?
    @Published var busy = false
    @Published var error: String?
    @Published var notice: String?

    var owner: String { uid ?? "local-guest" }
    var available: Bool { FirebaseApp.app() != nil }

    private var listener: AuthStateDidChangeListenerHandle?

    init() {
        guard FirebaseApp.app() != nil else { return }
        let current = Auth.auth().currentUser
        uid = current?.uid
        email = current?.email
        listener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            let id = user?.uid
            let address = user?.email
            Task { @MainActor in
                self?.uid = id
                self?.email = address
            }
        }
    }

    func authenticate(email: String, password: String, register: Bool) async {
        guard available else { error = "Firebase configuration missing."; return }
        busy = true
        error = nil
        notice = nil
        defer { busy = false }
        do {
            let result: AuthDataResult
            if register {
                result = try await Auth.auth().createUser(withEmail: email, password: password)
            } else {
                result = try await Auth.auth().signIn(withEmail: email, password: password)
            }
            uid = result.user.uid
            self.email = result.user.email
        } catch { self.error = error.localizedDescription }
    }

    func reset(email: String, language: AppLanguage) async {
        guard available else { error = "Firebase configuration missing."; return }
        busy = true
        defer { busy = false }
        error = nil
        notice = nil
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            notice = language.t("已送出重設要求，請檢查信箱。", "Reset request sent. Check your inbox.", "再設定リクエストを送信しました。メールを確認してください。")
        } catch { self.error = error.localizedDescription }
    }

    func signOut() {
        guard available else { return }
        do {
            try Auth.auth().signOut()
            uid = nil
            email = nil
            error = nil
        } catch { self.error = error.localizedDescription }
    }
}

struct ProfileView: View {
    @Environment(\.sillageLanguage) private var l
    @Environment(\.sillageOwner) private var owner
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var session: AccountSession
    @AppStorage("sillage.language") private var language = AppLanguage.zh.rawValue
    @AppStorage("sillage.appearance") private var appearance = "system"
    @State private var email = ""
    @State private var password = ""
    @State private var register = false
    @State private var dataError = ""
    @State private var confirmSignOut = false
    let scents: [Scent]
    let entries: [WearEntry]

    var body: some View {
        SillagePage {
            PageTitle(title: l.t("個人空間", "Your space", "マイページ"))

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "person.crop.circle").font(.system(size: 40, weight: .ultraLight))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.uid == nil ? l.t("訪客模式", "Guest mode", "ゲストモード") : l.t("已登入", "Signed in", "ログイン済み")).font(.headline)
                        Text(session.email ?? l.t("收藏儲存在這台裝置", "Collection is stored on this device", "コレクションは端末に保存されます"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                if session.uid == nil {
                    Picker(l.t("帳號", "Account", "アカウント"), selection: $register) {
                        Text(l.t("登入", "Sign in", "ログイン")).tag(false)
                        Text(l.t("註冊", "Register", "新規登録")).tag(true)
                    }.pickerStyle(.segmented)
                    TextField(l.t("電子郵件", "Email", "メール"), text: $email)
                        .textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .padding(12).background(Palette.paper, in: RoundedRectangle(cornerRadius: 8))
                    SecureField(l.t("密碼（至少 6 字元）", "Password (6+ characters)", "パスワード（6文字以上）"), text: $password)
                        .textContentType(register ? .newPassword : .password)
                        .padding(12).background(Palette.paper, in: RoundedRectangle(cornerRadius: 8))
                    PrimaryButton(title: register ? l.t("建立帳號", "Create account", "アカウント作成") : l.t("登入", "Sign in", "ログイン"), icon: "person") {
                        Task { await session.authenticate(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password, register: register) }
                    }.disabled(session.busy || !email.contains("@") || password.count < 6 || !session.available)
                    Button(l.t("忘記密碼？", "Forgot password?", "パスワードを忘れた場合")) {
                        Task { await session.reset(email: email.trimmingCharacters(in: .whitespacesAndNewlines), language: l) }
                    }.font(.caption).disabled(session.busy || !email.contains("@") || !session.available)
                    if !session.available {
                        Text(l.t("尚未找到 Firebase 設定檔，仍可使用本機功能。", "Firebase config is missing. Local features still work.", "Firebase設定がありません。ローカル機能は利用できます。")).font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    Button(l.t("登出", "Sign out", "ログアウト"), role: .destructive) { confirmSignOut = true }
                }
                if session.busy { ProgressView() }
                if let error = session.error { Text(error).font(.caption).foregroundStyle(.red).textSelection(.enabled) }
                if let notice = session.notice { Text(notice).font(.caption).foregroundStyle(.secondary) }
                Text(l.t("登入僅用於身分辨識；收藏與日記由 SwiftData 儲存在本機，訪客與各帳號資料分開，不會跨裝置同步。", "Authentication identifies your account. SwiftData stays on-device, separated by account; it does not sync.", "ログインは本人識別用です。データは端末内にアカウント別で保存され、同期されません。"))
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(18).background(Palette.surface, in: RoundedRectangle(cornerRadius: 12))

            SectionTitle(title: l.t("偏好設定", "Preferences", "設定"))
            VStack(spacing: 0) {
                Picker(l.t("語言", "Language", "言語"), selection: $language) {
                    ForEach(AppLanguage.allCases) { Text($0.display).tag($0.rawValue) }
                }.padding(14)
                Divider()
                Picker(l.t("外觀", "Appearance", "外観"), selection: $appearance) {
                    Text(l.t("跟隨系統", "System", "システム")).tag("system")
                    Text(l.t("淺色", "Light", "ライト")).tag("light")
                    Text(l.t("深色", "Dark", "ダーク")).tag("dark")
                }.padding(14)
            }.background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))

            SectionTitle(title: l.t("我的資料", "My data", "マイデータ"))
            HStack {
                stat(scents.filter { !$0.isWish }.count, l.t("收藏", "Owned", "所持"))
                stat(scents.filter(\.isWish).count, l.t("願望", "Wishlist", "欲しい"))
                stat(entries.count, l.t("紀錄", "Entries", "記録"))
            }
            if scents.isEmpty {
                PrimaryButton(title: l.t("載入範例收藏", "Load sample collection", "サンプルコレクションを追加"), icon: "plus") {
                    DemoCollection.insert(into: context, owner: owner)
                    do { try context.save() } catch { context.rollback(); dataError = error.localizedDescription }
                }
            }
            if !dataError.isEmpty { Text(dataError).font(.caption).foregroundStyle(.red) }

            Text("SILLAGE").font(.system(size: 21, design: .serif)).tracking(5)
            Text(l.t("版本 1.0 · 香水收藏與香氣日記", "Version 1.0 · Fragrance wardrobe & journal", "バージョン 1.0 · 香水と香りの日記"))
                .font(.caption).foregroundStyle(.secondary)
        }
        .confirmationDialog(l.t("確定登出？", "Sign out?", "ログアウトしますか？"), isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button(l.t("登出", "Sign out", "ログアウト"), role: .destructive) { session.signOut() }
        }
    }

    private func stat(_ count: Int, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(count)").font(.system(size: 29, design: .serif))
            Text(label).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding(14).background(Palette.surface, in: RoundedRectangle(cornerRadius: 8))
    }
}
