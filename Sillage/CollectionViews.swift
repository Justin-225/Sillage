import SwiftUI
import SwiftData
import PhotosUI
import UIKit
import TipKit

struct CollectionView: View {
    enum Filter: String, CaseIterable { case owned, wishlist, favorites }
    @Environment(\.sillageLanguage) private var l
    let scents: [Scent]
    @State private var filter: Filter = .owned
    @State private var family: ScentFamily?
    @State private var search = ""
    @State private var selected: Scent?
    @State private var add = false
    @State private var alphabetical = false
    private var visible: [Scent] {
        let matches = scents.filter { scent in
            let shelf = filter == .wishlist ? scent.isWish : filter == .favorites ? scent.favorite : !scent.isWish
            let found = search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || [scent.name, scent.brand, scent.family.title(l), scent.top, scent.middle, scent.base].contains { $0.localizedCaseInsensitiveContains(search) }
            return shelf && found && (family == nil || scent.family == family)
        }
        return alphabetical ? matches.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending } : matches
    }

    var body: some View {
        SillagePage {
            HStack(alignment: .top) {
                PageTitle(title: l.t("我的香水櫃", "My wardrobe", "香水コレクション"),
                          subtitle: l.t("\(scents.filter { !$0.isWish }.count) 款收藏", "\(scents.filter { !$0.isWish }.count) fragrances", "\(scents.filter { !$0.isWish }.count) 本の香水"))
                Button { add = true } label: {
                    Image(systemName: "plus").font(.title2.weight(.light)).foregroundStyle(.white)
                        .frame(width: 45, height: 45).background(Palette.dark, in: Circle())
                }.buttonStyle(.plain).accessibilityLabel(l.t("新增香水", "Add fragrance", "香水を追加"))
            }
            TipView(AddScentTip(language: l))
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(l.t("搜尋香水、品牌或香調", "Search name, brand or notes", "香水、ブランド、香調を検索"), text: $search)
                if !search.isEmpty { Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain) }
                Menu {
                    Button(l.t("最新加入", "Newest first", "追加順")) { alphabetical = false }
                    Button(l.t("名稱排序", "Name A–Z", "名前順")) { alphabetical = true }
                } label: { Image(systemName: "arrow.up.arrow.down").font(.subheadline).padding(5) }
                .accessibilityLabel(l.t("排序", "Sort", "並び替え"))
            }.padding(12).background(Palette.surface, in: RoundedRectangle(cornerRadius: 8))

            Picker(l.t("收藏類型", "Wardrobe", "コレクション"), selection: $filter) {
                Text(l.t("收藏", "Owned", "所持")).tag(Filter.owned)
                Text(l.t("願望清單", "Wishlist", "欲しい")).tag(Filter.wishlist)
                Text(l.t("最愛", "Favorites", "お気に入り")).tag(Filter.favorites)
            }.pickerStyle(.segmented)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(l.t("全部", "All", "すべて"), selected: family == nil) { family = nil }
                    ForEach(ScentFamily.allCases) { f in
                        chip(f.title(l), selected: family == f) { family = f }
                    }
                }
            }
            if visible.isEmpty {
                EmptyPanel(title: l.t("目前沒有香水", "Nothing here yet", "まだ香水がありません"), message: l.t("試試其他篩選條件，或新增一款香水。", "Change filters or add a fragrance.", "条件を変更するか香水を追加してください。"), icon: "drop")
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 24) {
                    ForEach(visible) { scent in
                        Button { selected = scent } label: { ScentTile(scent: scent) }.buttonStyle(.plain)
                    }
                }
            }
        }
        .sheet(isPresented: $add) { ScentEditor(initialWish: filter == .wishlist) }
        .sheet(item: $selected) { ScentDetailView(scent: $0) }
    }

    private func chip(_ name: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2), action)
        } label: {
            Text(name).font(.caption).padding(.horizontal, 14).padding(.vertical, 9)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Palette.dark : Palette.surface, in: Capsule())
        }.buttonStyle(.plain)
    }
}

struct ScentDetailView: View {
    @Environment(\.sillageLanguage) private var l
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let scent: Scent
    @State private var edit = false
    @State private var log = false
    @State private var confirmDelete = false
    @State private var error = ""

    var body: some View {
        NavigationStack {
            SillagePage {
                ScentArt(scent: scent).frame(height: 280)
                VStack(alignment: .leading, spacing: 7) {
                    Text(scent.brand.uppercased()).font(.caption).tracking(2).foregroundStyle(.secondary)
                    Text(scent.name).font(.system(size: 36, design: .serif))
                    HStack {
                        Label(scent.family.title(l), systemImage: scent.family.symbol).font(.caption)
                            .padding(9).background(Palette.surface, in: Capsule())
                        if scent.isWish {
                            Text(l.t("願望清單", "Wishlist", "欲しい")).font(.caption)
                                .padding(9).background(Palette.surface, in: Capsule())
                        }
                        Spacer()
                        Button { scent.favorite.toggle(); save() } label: {
                            Image(systemName: scent.favorite ? "heart.fill" : "heart").font(.title2)
                        }.accessibilityLabel(l.t("最愛", "Favorite", "お気に入り"))
                    }
                }
                if scent.rating > 0 {
                    HStack(spacing: 5) {
                        ForEach(1...5, id: \.self) { Image(systemName: $0 <= scent.rating ? "star.fill" : "star").foregroundStyle(Palette.gold) }
                    }
                }
                HStack(spacing: 9) {
                    if !scent.concentration.isEmpty { attribute(l.t("濃度", "Concentration", "濃度"), scent.concentration) }
                    if !scent.volume.isEmpty { attribute(l.t("容量", "Volume", "容量"), scent.volume + " ml") }
                    if !scent.price.isEmpty { attribute(l.t("價格", "Price", "価格"), scent.price) }
                }
                SectionTitle(title: l.t("香調", "Fragrance notes", "ノート"))
                if scent.isDemo { Text(l.t("展示資料 · 香調為可編輯的示例，非官方香調表。", "Sample data · Editable illustrative notes, not an official note pyramid.", "サンプルデータ・編集可能な参考ノートです。公式情報ではありません。")).font(.caption).foregroundStyle(.secondary) }
                VStack(spacing: 0) {
                    note(l.t("前調", "Top", "トップ"), scent.top, "sun.max")
                    Divider()
                    note(l.t("中調", "Heart", "ミドル"), scent.middle, "flower")
                    Divider()
                    note(l.t("後調", "Base", "ベース"), scent.base, "tree")
                }.padding(13).background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
                if !scent.memo.isEmpty {
                    SectionTitle(title: l.t("我的心得", "Personal notes", "感想"))
                    Text(scent.memo).font(.body).textSelection(.enabled)
                }
                if scent.isWish {
                    PrimaryButton(title: l.t("加入正式收藏", "Move to collection", "所持に移動"), icon: "checkmark") { scent.isWish = false; save() }
                } else {
                    PrimaryButton(title: l.t("記錄使用", "Log a wear", "使用を記録"), icon: "plus") { log = true }
                    Button(l.t("移至願望清單", "Move to wishlist", "欲しいに移動")) { scent.isWish = true; save() }.font(.subheadline)
                }
                Button(l.t("刪除香水", "Delete fragrance", "香水を削除"), role: .destructive) { confirmDelete = true }.font(.subheadline)
                if !error.isEmpty { Text(error).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle(l.t("香水詳情", "Fragrance", "香水の詳細")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l.t("關閉", "Close", "閉じる")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(l.t("編輯", "Edit", "編集")) { edit = true } }
            }
        }
        .sheet(isPresented: $edit) { ScentEditor(scent: scent) }
        .sheet(isPresented: $log) { WearEditor(scents: [scent], initialScent: scent.id) }
        .confirmationDialog(l.t("刪除這款香水？日記將保留。", "Delete fragrance? Journal entries stay.", "香水を削除しますか？日記は残ります。"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(l.t("刪除", "Delete", "削除"), role: .destructive) {
                context.delete(scent)
                do { try context.save(); dismiss() }
                catch { context.rollback(); self.error = error.localizedDescription }
            }
        }
    }

    private func save() {
        do { try context.save() } catch { context.rollback(); self.error = error.localizedDescription }
    }
    private func attribute(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.medium))
        }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 8))
    }
    private func note(_ label: String, _ value: String, _ icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(scent.family.color).frame(width: 24)
            Text(label).font(.subheadline.weight(.medium)).frame(width: 62, alignment: .leading)
            Text(value.isEmpty ? "—" : value).font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }.padding(10)
    }
}

struct ScentEditor: View {
    @Environment(\.sillageLanguage) private var l
    @Environment(\.sillageOwner) private var owner
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let scent: Scent?
    @State private var name: String
    @State private var brand: String
    @State private var family: ScentFamily
    @State private var top: String
    @State private var middle: String
    @State private var base: String
    @State private var volume: String
    @State private var price: String
    @State private var concentration: String
    @State private var memo: String
    @State private var rating: Int
    @State private var wish: Bool
    @State private var imageURL: String
    @State private var photo: Data?
    @State private var picker: PhotosPickerItem?
    @State private var error = ""

    init(scent: Scent? = nil, initialWish: Bool = false) {
        self.scent = scent
        _name = State(initialValue: scent?.name ?? "")
        _brand = State(initialValue: scent?.brand ?? "")
        _family = State(initialValue: scent?.family ?? .other)
        _top = State(initialValue: scent?.top ?? "")
        _middle = State(initialValue: scent?.middle ?? "")
        _base = State(initialValue: scent?.base ?? "")
        _volume = State(initialValue: scent?.volume ?? "")
        _price = State(initialValue: scent?.price ?? "")
        _concentration = State(initialValue: scent?.concentration ?? "")
        _memo = State(initialValue: scent?.memo ?? "")
        _rating = State(initialValue: scent?.rating ?? 0)
        _wish = State(initialValue: scent?.isWish ?? initialWish)
        _imageURL = State(initialValue: scent?.imageURL ?? "")
        _photo = State(initialValue: scent?.photo)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section(l.t("基本資料", "Details", "基本情報")) {
                    TextField(l.t("香水名稱", "Fragrance name", "香水名"), text: $name)
                    TextField(l.t("品牌", "Brand", "ブランド"), text: $brand)
                    Picker(l.t("香調分類", "Family", "香調"), selection: $family) {
                        ForEach(ScentFamily.allCases) { Text($0.title(l)).tag($0) }
                    }
                    Picker(l.t("濃度", "Concentration", "濃度"), selection: $concentration) {
                        ForEach(["", "EDC", "EDT", "EDP", "Parfum", "Extrait"], id: \.self) { Text($0.isEmpty ? "—" : $0).tag($0) }
                    }
                    TextField(l.t("容量（ml）", "Volume (ml)", "容量（ml）"), text: $volume).keyboardType(.decimalPad)
                    TextField(l.t("價格（含幣別）", "Price with currency", "価格（通貨含む）"), text: $price)
                    Toggle(l.t("加入願望清單", "Wishlist", "欲しいリスト"), isOn: $wish)
                }
                Section(l.t("香調", "Notes", "ノート")) {
                    TextField(l.t("前調", "Top notes", "トップノート"), text: $top, axis: .vertical)
                    TextField(l.t("中調", "Heart notes", "ミドルノート"), text: $middle, axis: .vertical)
                    TextField(l.t("後調", "Base notes", "ベースノート"), text: $base, axis: .vertical)
                }
                Section(l.t("照片", "Image", "写真")) {
                    if let photo, let image = UIImage(data: photo) {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180)
                        Button(l.t("移除照片", "Remove photo", "写真を削除"), role: .destructive) { self.photo = nil; picker = nil }
                    }
                    PhotosPicker(selection: $picker, matching: .images) {
                        Label(l.t("從照片圖庫選擇", "Choose from photos", "写真を選択"), systemImage: "photo")
                    }
                    TextField(l.t("或輸入有授權的 HTTPS 圖片網址", "Or enter a permitted HTTPS image URL", "許可されたHTTPS画像URL"), text: $imageURL)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Text(l.t("照片優先顯示；網路圖片使用 Kingfisher 載入與快取。", "Personal photo takes priority; web images use Kingfisher caching.", "写真が優先され、ネット画像はKingfisherでキャッシュします。")).font(.caption).foregroundStyle(.secondary)
                }
                Section(l.t("個人評價", "Personal review", "評価")) {
                    RatingPicker(rating: $rating)
                    TextField(l.t("心得、使用情境、持香感受…", "Impressions, occasions, longevity…", "感想、使用シーン、持続時間…"), text: $memo, axis: .vertical).lineLimit(3...8)
                }
                if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
            }
            .navigationTitle(scent == nil ? l.t("新增香水", "Add fragrance", "香水を追加") : l.t("編輯香水", "Edit fragrance", "香水を編集"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l.t("取消", "Cancel", "キャンセル")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(l.t("儲存", "Save", "保存"), action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || brand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .task(id: picker) {
            guard let picker else { return }
            do {
                guard let data = try await picker.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                    error = l.t("無法讀取照片", "Cannot load image", "写真を読み込めません"); return
                }
                guard !Task.isCancelled else { return }
                self.photo = image.jpegData(compressionQuality: 0.78) ?? data
            } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
        }
    }
    private func save() {
        let url = imageURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !url.isEmpty && (URL(string: url)?.scheme?.lowercased() != "https" || URL(string: url)?.host == nil) {
            error = l.t("請輸入有效的 HTTPS 網址。", "Enter a valid HTTPS URL.", "有効なHTTPS URLを入力してください。"); return
        }
        let item = scent ?? Scent(owner: owner, name: name, brand: brand)
        item.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        item.brand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        item.family = family; item.top = top; item.middle = middle; item.base = base
        item.volume = volume; item.price = price; item.concentration = concentration
        item.memo = memo; item.rating = rating; item.isWish = wish
        item.photo = photo; item.imageURL = url
        if scent == nil { context.insert(item) }
        do {
            try context.save()
            AddScentTip(language: l).invalidate(reason: .actionPerformed)
            dismiss()
        } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
