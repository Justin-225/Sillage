import SwiftUI
import SwiftData
import Charts

struct JournalView: View {
    enum Panel: String { case timeline, stats }
    @Environment(\.sillageLanguage) private var l
    @Environment(\.modelContext) private var context
    let scents: [Scent]
    let entries: [WearEntry]
    @State private var panel: Panel = .timeline
    @State private var add = false
    @State private var edit: WearEntry?
    @State private var deleting: WearEntry?
    @State private var showDelete = false
    @State private var period = 0
    @State private var error = ""
    private var shown: [WearEntry] {
        guard period > 0 else { return entries }
        let start = Calendar.current.date(byAdding: .day, value: -(period - 1), to: Calendar.current.startOfDay(for: .now)) ?? .now
        return entries.filter { $0.date >= start }
    }

    var body: some View {
        SillagePage {
            HStack(alignment: .top) {
                PageTitle(title: l.t("香氣日記", "Scent journal", "香りの日記"),
                          subtitle: l.t("用香氣記住生活", "Keep memories through scent", "香りで日々を記憶する"))
                Button { add = true } label: {
                    Image(systemName: "plus").font(.title2.weight(.light)).foregroundStyle(.white)
                        .frame(width: 45, height: 45).background(Palette.dark, in: Circle())
                }.buttonStyle(.plain).disabled(scents.isEmpty)
                    .accessibilityLabel(l.t("新增日記", "Add journal entry", "日記を追加"))
            }
            Picker(l.t("檢視", "View", "表示"), selection: $panel) {
                Text(l.t("使用紀錄", "Timeline", "タイムライン")).tag(Panel.timeline)
                Text(l.t("香氣分析", "Scent DNA", "香りの分析")).tag(Panel.stats)
            }.pickerStyle(.segmented)
            Picker(l.t("時間範圍", "Period", "期間"), selection: $period) {
                Text(l.t("全部", "All", "すべて")).tag(0)
                Text(l.t("近 7 天", "7 days", "7日")).tag(7)
                Text(l.t("近 30 天", "30 days", "30日")).tag(30)
            }.pickerStyle(.segmented)

            if panel == .stats {
                ScentStatistics(scents: scents, entries: shown)
            } else if shown.isEmpty {
                EmptyPanel(title: l.t("還沒有香氣紀錄", "No memories yet", "記録はまだありません"),
                           message: l.t("選擇一款香水，記下你今天的感受。", "Choose a scent and capture today's impression.", "香水を選び、今日の感想を記録しましょう。"), icon: "book")
                PrimaryButton(title: l.t("新增紀錄", "New entry", "新規記録"), icon: "plus") { add = true }.disabled(scents.isEmpty)
            } else {
                ForEach(shown) { entry in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(entry.date.formatted(.dateTime.year().month().day().locale(l.locale)))
                                .font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Menu {
                                Button(l.t("編輯", "Edit", "編集")) { edit = entry }
                                Button(l.t("刪除", "Delete", "削除"), role: .destructive) { deleting = entry; showDelete = true }
                            } label: { Image(systemName: "ellipsis").padding(6) }
                        }
                        HStack(spacing: 12) {
                            BottleArtwork(family: entry.family).frame(width: 64, height: 78).clipShape(RoundedRectangle(cornerRadius: 6))
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entry.scentName).font(.system(size: 22, design: .serif))
                                Text(entry.brand).font(.caption).foregroundStyle(.secondary)
                                if !entry.occasion.isEmpty || !entry.mood.isEmpty {
                                    Text([entry.occasion, entry.mood].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                        }
                        if !entry.note.isEmpty { Text(entry.note).font(.subheadline).foregroundStyle(.secondary) }
                        if entry.rating > 0 {
                            HStack(spacing: 3) { ForEach(1...entry.rating, id: \.self) { _ in Image(systemName: "star.fill").font(.caption).foregroundStyle(Palette.gold) } }
                        }
                    }.padding(15).background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        }
        .sheet(isPresented: $add) { WearEditor(scents: scents) }
        .sheet(item: $edit) { WearEditor(scents: scents, entry: $0) }
        .confirmationDialog(l.t("刪除這筆紀錄？", "Delete this entry?", "記録を削除しますか？"), isPresented: $showDelete, titleVisibility: .visible) {
            Button(l.t("刪除", "Delete", "削除"), role: .destructive) {
                if let deleting {
                    context.delete(deleting)
                    do { try context.save() } catch { context.rollback(); self.error = error.localizedDescription }
                }
                deleting = nil
            }
        }
    }
}

struct WearEditor: View {
    @Environment(\.sillageLanguage) private var l
    @Environment(\.sillageOwner) private var owner
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let scents: [Scent]
    let entry: WearEntry?
    @State private var chosen: UUID?
    @State private var date: Date
    @State private var occasion: String
    @State private var mood: String
    @State private var note: String
    @State private var rating: Int
    @State private var error = ""
    init(scents: [Scent], initialScent: UUID? = nil, entry: WearEntry? = nil) {
        self.scents = scents
        self.entry = entry
        let storedID = entry?.scentID
        _chosen = State(initialValue: entry != nil ? storedID : (initialScent ?? scents.first?.id))
        _date = State(initialValue: entry?.date ?? .now)
        _occasion = State(initialValue: entry?.occasion ?? "")
        _mood = State(initialValue: entry?.mood ?? "")
        _note = State(initialValue: entry?.note ?? "")
        _rating = State(initialValue: entry?.rating ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(l.t("香水與時間", "Fragrance & time", "香水と日時")) {
                    Picker(l.t("香水", "Fragrance", "香水"), selection: $chosen) {
                        if let entry, !scents.contains(where: { $0.id == entry.scentID }) {
                            Text(entry.scentName).tag(entry.scentID)
                        }
                        if entry == nil { Text(l.t("請選擇", "Choose", "選択")).tag(nil as UUID?) }
                        ForEach(scents) { Text($0.name).tag(Optional($0.id)) }
                    }
                    DatePicker(l.t("日期與時間", "Date and time", "日時"), selection: $date, in: ...Date.now)
                }
                Section(l.t("當下感受", "The moment", "その時の気分")) {
                    TextField(l.t("場合，例如上課、約會", "Occasion, e.g. class or date", "シーン（授業、デートなど）"), text: $occasion)
                    TextField(l.t("心情，例如放鬆、愉快", "Mood, e.g. calm or happy", "気分（落ち着き、楽しいなど）"), text: $mood)
                    RatingPicker(rating: $rating)
                    TextField(l.t("留下今天的香氣回憶…", "Capture today's scent memory…", "今日の香りの思い出…"), text: $note, axis: .vertical).lineLimit(4...10)
                }
                if !error.isEmpty { Text(error).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle(entry == nil ? l.t("新增紀錄", "New entry", "新規記録") : l.t("編輯紀錄", "Edit entry", "記録を編集"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l.t("取消", "Cancel", "キャンセル")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(l.t("儲存", "Save", "保存"), action: save).disabled(entry == nil && chosen == nil) }
            }
        }
    }

    private func save() {
        let scent = scents.first { $0.id == chosen }
        if let entry {
            if let scent {
                entry.scentID = scent.id; entry.scentName = scent.name; entry.brand = scent.brand; entry.familyRaw = scent.familyRaw
            }
            entry.date = date; entry.occasion = occasion; entry.mood = mood; entry.note = note; entry.rating = rating
        } else if let scent {
            context.insert(WearEntry(owner: owner, scent: scent, date: date, occasion: occasion, mood: mood, note: note, rating: rating))
        } else { return }
        do { try context.save(); dismiss() }
        catch { context.rollback(); self.error = error.localizedDescription }
    }
}

struct ScentStatistics: View {
    struct FamilyCount: Identifiable {
        let family: ScentFamily
        let count: Int
        var id: String { family.rawValue }
    }
    struct Usage: Identifiable {
        let name: String
        let count: Int
        var id: String { name }
    }
    @Environment(\.sillageLanguage) private var l
    let scents: [Scent]
    let entries: [WearEntry]
    private var families: [FamilyCount] {
        ScentFamily.allCases.compactMap { family in
            let count = entries.filter { $0.family == family }.count
            return count == 0 ? nil : FamilyCount(family: family, count: count)
        }.sorted { $0.count == $1.count ? $0.family.rawValue < $1.family.rawValue : $0.count > $1.count }
    }
    private var usage: [Usage] {
        Dictionary(grouping: entries, by: { "\($0.brand) · \($0.scentName)" })
            .map { Usage(name: $0.key, count: $0.value.count) }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(entries.count)").font(.system(size: 36, design: .serif))
                    Text(l.t("使用次數", "Wears logged", "使用回数")).font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 5) {
                    Text(families.first?.family.title(l) ?? "—").font(.system(size: 29, design: .serif))
                    Text(l.t("最常使用香調", "Top family", "最多香調")).font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.padding(17).background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
            if entries.isEmpty {
                EmptyPanel(title: l.t("尚無分析資料", "Not enough data", "分析データなし"),
                           message: l.t("新增使用紀錄後自動產生真實統計。", "Log a wear to generate real statistics.", "使用記録を追加すると統計が生成されます。"), icon: "chart.bar")
            } else {
                SectionTitle(title: l.t("香調分布", "Olfactive profile", "香調の分布"))
                Chart(families) { item in
                    SectorMark(angle: .value("Count", item.count), innerRadius: .ratio(0.62), angularInset: 2)
                        .foregroundStyle(item.family.color)
                        .cornerRadius(3)
                        .accessibilityLabel(Text(item.family.title(l)))
                        .accessibilityValue(Text("\(item.count)"))
                }.frame(height: 215).chartLegend(.hidden)
                ForEach(families) { item in
                    HStack {
                        Circle().fill(item.family.color).frame(width: 10, height: 10)
                        Text(item.family.title(l)).font(.subheadline)
                        Spacer()
                        Text("\(item.count)").font(.subheadline.monospacedDigit())
                        Text(Double(item.count) / Double(entries.count), format: .percent.precision(.fractionLength(0)))
                            .font(.caption).foregroundStyle(.secondary).frame(width: 48, alignment: .trailing)
                    }
                }
                SectionTitle(title: l.t("最常使用的香水", "Most worn", "よく使う香水"))
                ForEach(usage.prefix(6)) { item in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(item.name).font(.caption).lineLimit(2)
                            Spacer()
                            Text("\(item.count)").font(.caption.monospacedDigit())
                        }
                        Chart([item]) { value in
                            BarMark(x: .value("Count", value.count), y: .value("Scent", value.name))
                                .foregroundStyle(Palette.gold).cornerRadius(3)
                        }
                        .chartXScale(domain: 0...max(1, usage.first?.count ?? 1))
                        .chartXAxis(.hidden).chartYAxis(.hidden)
                        .frame(height: 16)
                    }
                }
            }
        }
    }
}
