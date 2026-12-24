import SwiftUI
import SwiftData
import TipKit

struct ContentView: View {
    @StateObject private var session = AccountSession()
    @AppStorage("sillage.language") private var language = AppLanguage.zh.rawValue
    @AppStorage("sillage.appearance") private var appearance = "system"

    var body: some View {
        let l = AppLanguage(rawValue: language) ?? .zh
        SillageTabs()
            .id(session.owner)
            .environmentObject(session)
            .environment(\.sillageLanguage, l)
            .environment(\.sillageOwner, session.owner)
            .environment(\.locale, l.locale)
            .tint(Palette.gold)
            .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
    }
}

struct SillageTabs: View {
    enum Tab: Hashable { case home, collection, advisor, journal, profile }
    @Environment(\.sillageLanguage) private var l
    @Environment(\.sillageOwner) private var owner
    @Environment(\.modelContext) private var context
    @Query(sort: \Scent.created, order: .reverse) private var allScents: [Scent]
    @Query(sort: \WearEntry.date, order: .reverse) private var allEntries: [WearEntry]
    @State private var tab: Tab = .home
    @State private var advisorMode: AdvisorMode = .daily
    @State private var seedError = ""

    private var scents: [Scent] { allScents.filter { $0.owner == owner } }
    private var entries: [WearEntry] { allEntries.filter { $0.owner == owner } }

    var body: some View {
        TabView(selection: $tab) {
            HomeView(scents: scents, entries: entries,
                     onCollection: { tab = .collection },
                     onAdvisor: { mode in advisorMode = mode; tab = .advisor })
                .tabItem { Label(l.t("首頁", "Home", "ホーム"), systemImage: "house") }.tag(Tab.home)
            CollectionView(scents: scents)
                .tabItem { Label(l.t("收藏", "Collection", "コレクション"), systemImage: "square.grid.2x2") }.tag(Tab.collection)
            AdvisorView(scents: scents.filter { !$0.isWish }, mode: $advisorMode)
                .tabItem { Label(l.t("顧問", "Atelier", "アトリエ"), systemImage: "sparkles") }.tag(Tab.advisor)
            JournalView(scents: scents.filter { !$0.isWish }, entries: entries)
                .tabItem { Label(l.t("日記", "Journal", "日記"), systemImage: "book.closed") }.tag(Tab.journal)
            ProfileView(scents: scents, entries: entries)
                .tabItem { Label(l.t("個人", "Profile", "マイページ"), systemImage: "person.crop.circle") }.tag(Tab.profile)
        }
        
        .alert(l.t("資料儲存失敗", "Storage error", "保存エラー"), isPresented: Binding(
            get: { !seedError.isEmpty }, set: { if !$0 { seedError = "" } }
        )) { Button("OK") { seedError = "" } } message: { Text(seedError) }
    }
}

struct HomeView: View {
    @Environment(\.sillageLanguage) private var l
    let scents: [Scent]
    let entries: [WearEntry]
    let onCollection: () -> Void
    let onAdvisor: (AdvisorMode) -> Void
    @State private var selected: Scent?
    @State private var showLog = false
    private var owned: [Scent] { scents.filter { !$0.isWish } }
    private var featured: Scent? {
        guard !owned.isEmpty else { return nil }
        let sorted = owned.sorted { $0.name < $1.name }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0
        return sorted[day % sorted.count]
    }

    var body: some View {
        SillagePage {
            HStack {
                Text("SILLAGE").font(.system(size: 29, design: .serif)).tracking(6)
                Spacer()
                Image(systemName: "drop").foregroundStyle(Palette.gold).font(.title2)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(Date.now.formatted(.dateTime.month(.wide).day().weekday(.wide).locale(l.locale)))
                    .font(.caption).foregroundStyle(.secondary)
                Text(l.t("今天，想留下什麼香氣？", "What will you leave in the air?", "今日は、どんな香りを残す？"))
                    .font(.system(size: 34, weight: .regular, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let featured {
                Button { selected = featured } label: {
                    HStack(spacing: 13) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(l.t("今日收藏靈感", "From your wardrobe", "今日の香りのヒント"))
                                .font(.caption).foregroundStyle(.white.opacity(0.67))
                            Spacer(minLength: 4)
                            Text(featured.name).font(.system(size: 30, design: .serif)).fixedSize(horizontal: false, vertical: true)
                            Text(featured.brand).font(.caption).foregroundStyle(.white.opacity(0.72))
                            Text(featured.family.title(l)).font(.caption)
                            Spacer(minLength: 4)
                            HStack { Text(l.t("查看詳情", "Discover", "詳しく見る")); Image(systemName: "arrow.up.right") }.font(.caption)
                        }.foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                        ScentArt(scent: featured).frame(width: 116, height: 184)
                    }.padding(18).frame(minHeight: 224)
                        .background(LinearGradient(colors: [Palette.dark, featured.family.color.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
            } else {
                EmptyPanel(title: l.t("開始收藏", "Start your wardrobe", "コレクションを始める"), message: l.t("先加入一款喜歡的香水。", "Add your first fragrance.", "好きな香水を追加しましょう。"), icon: "drop")
                PrimaryButton(title: l.t("開啟香水櫃", "Open collection", "コレクションへ"), icon: "plus", action: onCollection)
            }

            HStack(spacing: 12) {
                action(l.t("AI 選香", "Find a scent", "香りを選ぶ"), l.t("今天適合哪一款？", "For today's moment", "今日に合う香り"), "sparkles") { onAdvisor(.daily) }
                action(l.t("混噴實驗室", "Layering lab", "重ね付け"), l.t("兩款香氣的新層次", "Two scents, new layers", "香りの組み合わせ"), "square.stack") { onAdvisor(.layer) }
            }
            HStack {
                SectionTitle(title: l.t("我的香水櫃", "My wardrobe", "コレクション"))
                Spacer()
                Button(action: onCollection) {
                    Label(l.t("全部", "View all", "すべて"), systemImage: "arrow.right").font(.caption)
                }
            }
            if !owned.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 13) {
                        ForEach(owned.prefix(8)) { scent in
                            Button { selected = scent } label: { ScentTile(scent: scent).frame(width: 145) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }

            SectionTitle(title: l.t("今日紀錄", "Today's journal", "今日の記録"))
            let today = entries.filter { Calendar.current.isDateInToday($0.date) }
            if today.isEmpty { Text(l.t("今天還沒記錄香水。", "No fragrance logged today.", "今日の記録はまだありません。")).font(.subheadline).foregroundStyle(.secondary) }
            ForEach(today.prefix(3)) { entry in
                HStack {
                    Circle().fill(entry.family.color).frame(width: 9, height: 9)
                    Text(entry.scentName).font(.subheadline)
                    Spacer()
                    Text(entry.date, style: .time).font(.caption).foregroundStyle(.secondary)
                }
            }
            PrimaryButton(title: l.t("記錄今日香氣", "Log a fragrance", "香りを記録"), icon: "plus") { showLog = true }
                .disabled(owned.isEmpty)
        }
        .sheet(item: $selected) { ScentDetailView(scent: $0) }
        .sheet(isPresented: $showLog) { WearEditor(scents: owned) }
    }
    private func action(_ title: String, _ subtitle: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: icon).font(.system(size: 25, weight: .light)).foregroundStyle(Palette.gold)
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
        }.buttonStyle(.plain)
    }
}
