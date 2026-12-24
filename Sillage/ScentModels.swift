import Foundation
import SwiftData
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case zh = "zh-Hant", en = "en", ja = "ja"
    var id: String { rawValue }
    var display: String {
        switch self {
        case .zh: "繁體中文"
        case .en: "English"
        case .ja: "日本語"
        }
    }
    func t(_ zh: String, _ en: String, _ ja: String) -> String {
        switch self {
        case .zh: zh
        case .en: en
        case .ja: ja
        }
    }
    var locale: Locale { Locale(identifier: rawValue) }
}

private struct SillageLanguageKey: EnvironmentKey {
    static let defaultValue = AppLanguage.zh
}
private struct SillageOwnerKey: EnvironmentKey {
    static let defaultValue = "local-guest"
}
extension EnvironmentValues {
    var sillageLanguage: AppLanguage {
        get { self[SillageLanguageKey.self] }
        set { self[SillageLanguageKey.self] = newValue }
    }
    var sillageOwner: String {
        get { self[SillageOwnerKey.self] }
        set { self[SillageOwnerKey.self] = newValue }
    }
}

enum ScentFamily: String, CaseIterable, Identifiable {
    case woody, citrus, floral, musk, amber, aquatic, gourmand, aromatic, other
    var id: String { rawValue }
    func title(_ l: AppLanguage) -> String {
        switch self {
        case .woody: l.t("木質", "Woody", "ウッディ")
        case .citrus: l.t("柑橘", "Citrus", "シトラス")
        case .floral: l.t("花香", "Floral", "フローラル")
        case .musk: l.t("麝香", "Musk", "ムスク")
        case .amber: l.t("琥珀", "Amber", "アンバー")
        case .aquatic: l.t("水生", "Aquatic", "アクア")
        case .gourmand: l.t("美食", "Gourmand", "グルマン")
        case .aromatic: l.t("芳香", "Aromatic", "アロマティック")
        case .other: l.t("其他", "Other", "その他")
        }
    }
    var color: Color {
        switch self {
        case .woody: Color(hex: 0x79614D)
        case .citrus: Color(hex: 0xB38E44)
        case .floral: Color(hex: 0xA78087)
        case .musk: Color(hex: 0x98968B)
        case .amber: Color(hex: 0xB47B43)
        case .aquatic: Color(hex: 0x688D95)
        case .gourmand: Color(hex: 0x94665C)
        case .aromatic: Color(hex: 0x78866E)
        case .other: Color(hex: 0x8A8784)
        }
    }
    var symbol: String {
        switch self {
        case .woody: "tree"
        case .citrus: "sun.max"
        case .floral: "flower"
        case .musk: "cloud"
        case .amber: "flame"
        case .aquatic: "water.waves"
        case .gourmand: "cup.and.saucer"
        case .aromatic: "leaf"
        case .other: "sparkle"
        }
    }
}

@Model
final class Scent {
    var id: UUID = UUID()
    var owner: String = "local-guest"
    var name: String = ""
    var brand: String = ""
    var familyRaw: String = ScentFamily.other.rawValue
    var top: String = ""
    var middle: String = ""
    var base: String = ""
    var volume: String = ""
    var price: String = ""
    var concentration: String = ""
    var memo: String = ""
    var rating: Int = 0
    var isWish: Bool = false
    var favorite: Bool = false
    var isDemo: Bool = false
    var imageURL: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var created: Date = Date()

    init(owner: String, name: String, brand: String, family: ScentFamily = .other) {
        self.owner = owner
        self.name = name
        self.brand = brand
        self.familyRaw = family.rawValue
    }

    var family: ScentFamily {
        get { ScentFamily(rawValue: familyRaw) ?? .other }
        set { familyRaw = newValue.rawValue }
    }
}

@Model
final class WearEntry {
    var id: UUID = UUID()
    var owner: String = "local-guest"
    var scentID: UUID?
    var scentName: String = ""
    var brand: String = ""
    var familyRaw: String = ScentFamily.other.rawValue
    var date: Date = Date()
    var occasion: String = ""
    var mood: String = ""
    var note: String = ""
    var rating: Int = 0

    init(owner: String, scent: Scent, date: Date, occasion: String,
         mood: String, note: String, rating: Int) {
        self.owner = owner
        self.scentID = scent.id
        self.scentName = scent.name
        self.brand = scent.brand
        self.familyRaw = scent.familyRaw
        self.date = date
        self.occasion = occasion
        self.mood = mood
        self.note = note
        self.rating = rating
    }

    var family: ScentFamily { ScentFamily(rawValue: familyRaw) ?? .other }
}

@MainActor
enum DemoCollection {
    static func insert(into context: ModelContext, owner: String) {
        let rows: [(String, String, ScentFamily, String, String, String)] = [
            ("Jazz Club", "Maison Margiela", .amber, "Pink pepper", "Rum", "Tobacco, vanilla"),
            ("Oud Wood", "Tom Ford", .woody, "Cardamom", "Oud", "Sandalwood"),
            ("Eau des Sens", "Diptyque", .citrus, "", "", ""),
            ("Lazy Sunday Morning", "Maison Margiela", .musk, "Lily of the valley", "Iris", "White musk"),
            ("Terre d’Hermès", "Hermès", .woody, "Orange", "Mineral accord", "Cedar"),
            ("L’Eau d’Issey", "Issey Miyake", .aquatic, "", "", "")
        ]
        for (name, brand, family, top, middle, base) in rows {
            let scent = Scent(owner: owner, name: name, brand: brand, family: family)
            scent.isDemo = true
            scent.top = top
            scent.middle = middle
            scent.base = base
            context.insert(scent)
        }
    }
}
