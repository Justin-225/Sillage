import SwiftUI
import UIKit
import Kingfisher
import TipKit

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

enum Palette {
    static let gold = Color(hex: 0xAE936D)
    static let dark = Color(hex: 0x27231F)
    static let ivory = Color(hex: 0xF7F4EE)
    static let paper = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.10, blue: 0.09, alpha: 1)
        : UIColor(red: 0.97, green: 0.96, blue: 0.93, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.16, green: 0.15, blue: 0.14, alpha: 1)
        : UIColor(red: 0.93, green: 0.91, blue: 0.87, alpha: 1)
    })
}

struct PageTitle: View {
    let title: String
    var subtitle: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 34, weight: .regular, design: .serif))
                .accessibilityAddTraits(.isHeader)
            if !subtitle.isEmpty {
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PrimaryButton: View {
    let title: String
    var icon: String = "arrow.right"
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: icon)
            }
            .padding(16)
            .foregroundStyle(.white)
            .background(Palette.dark, in: RoundedRectangle(cornerRadius: 10))
        }.buttonStyle(.plain)
    }
}

struct SectionTitle: View {
    let title: String
    var body: some View {
        Text(title).font(.system(size: 23, design: .serif))
            .accessibilityAddTraits(.isHeader)
    }
}

struct SillagePage<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) { content }
                .padding(.horizontal, 22)
                .padding(.vertical, 22)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Palette.paper.ignoresSafeArea())
    }
}

struct BottleArtwork: View {
    let family: ScentFamily
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: [family.color.opacity(0.12), family.color.opacity(0.35)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Ellipse().fill(family.color.opacity(0.18))
                    .frame(width: w * 0.78, height: h * 0.13)
                    .blur(radius: 8).offset(y: h * 0.35)
                VStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(LinearGradient(colors: [.black, Color(hex: 0x49423C), .black],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: w * 0.23, height: h * 0.16)
                    Rectangle().fill(Palette.gold).frame(width: w * 0.14, height: h * 0.04)
                    ZStack {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(LinearGradient(colors: [family.color.opacity(0.48), family.color, family.color.opacity(0.72)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                        RoundedRectangle(cornerRadius: 7).strokeBorder(.white.opacity(0.38), lineWidth: 1.5)
                        RoundedRectangle(cornerRadius: 5).strokeBorder(.white.opacity(0.18), lineWidth: 2)
                            .padding(5)
                        VStack(spacing: 5) {
                            Text("SILLAGE").font(.system(size: max(7, w * 0.052), design: .serif)).tracking(1.3)
                            Rectangle().fill(Palette.gold.opacity(0.5)).frame(height: 1)
                            Image(systemName: family.symbol).font(.system(size: max(9, w * 0.06), weight: .light))
                        }
                        .foregroundStyle(Palette.dark)
                        .padding(8)
                        .frame(width: w * 0.37)
                        .background(Palette.ivory)
                    }.frame(width: w * 0.54, height: h * 0.49)
                }
                .shadow(color: .black.opacity(0.16), radius: 9, x: 6, y: 8)
            }
        }
        .accessibilityHidden(true)
    }
}

struct ScentArt: View {
    let scent: Scent
    var body: some View {
        GeometryReader { geo in
            ZStack {
                BottleArtwork(family: scent.family)
                if let data = scent.photo, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height).clipped()
                } else if let url = URL(string: scent.imageURL), url.scheme?.lowercased() == "https" {
                    KFImage(url)
                        .placeholder { ProgressView().tint(Palette.gold) }
                        .resizable().scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct ScentTile: View {
    @Environment(\.sillageLanguage) private var l
    let scent: Scent
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ScentArt(scent: scent).frame(height: 165)
                .overlay(alignment: .topTrailing) {
                    if scent.favorite {
                        Image(systemName: "heart.fill").font(.caption).foregroundStyle(Palette.dark)
                            .padding(9).background(Palette.ivory, in: Circle()).padding(8)
                    }
                }
            Text(scent.brand.uppercased()).font(.system(size: 9, weight: .medium)).tracking(1)
                .foregroundStyle(.secondary).lineLimit(1)
            Text(scent.name).font(.system(size: 19, design: .serif)).lineLimit(1)
            Text(scent.family.title(l)).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EmptyPanel: View {
    let title: String
    let message: String
    let icon: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 34, weight: .ultraLight)).foregroundStyle(Palette.gold)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(30).frame(maxWidth: .infinity)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct AddScentTip: Tip {
    var language: AppLanguage
    var title: Text { Text(language.t("建立你的香水櫃", "Build your wardrobe", "香水コレクションを作成")) }
    var message: Text? { Text(language.t("點擊＋新增香水，記錄香調或加入照片。", "Tap + to add a fragrance, notes and a photo.", "＋から香水や香り、写真を追加できます。")) }
    var image: Image? { Image(systemName: "square.and.pencil") }
}

struct RatingPicker: View {
    @Binding var rating: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { number in
                Button {
                    rating = rating == number ? 0 : number
                } label: {
                    Image(systemName: number <= rating ? "star.fill" : "star")
                        .font(.title3).foregroundStyle(Palette.gold)
                }.buttonStyle(.borderless)
                    .accessibilityLabel("\(number)/5")
            }
        }
    }
}
