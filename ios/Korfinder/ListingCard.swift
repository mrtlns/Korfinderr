import SwiftUI

struct ListingCard: View {
    let listing: ListingOut
    var showDescription: Bool = true

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Аватар
            ZStack {
                if let url = listing.photoURL {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            Color.gray.opacity(0.3)
                        }
                    }
                } else {
                    Circle().fill(KorColor.brand.opacity(0.25))
                    Image(systemName: listing.isTutor ? "graduationcap.fill" : "person.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(KorColor.brand)
                }
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 6) {
                Text(listing.title)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundStyle(.primary)

                // Теги (Предмет, Город, Формат)
                FlowLayout(tags, id: \.self, spacing: 4) { tag in
                    Text(tag)
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(.secondary)
                }
                
                // Цена
                if let price = listing.price_per_hour {
                    Text("\(Int(price)) zł/h")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(KorColor.brand)
                }

                // Описание (если нужно)
                if showDescription, let desc = listing.description, !desc.isEmpty {
                    Text(desc)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .kor_liquidGlass(cornerRadius: 18)
    }
    
    private var tags: [String] {
        var t: [String] = []
        if let s = listing.subject { t.append(s) }
        if let c = listing.city { t.append(c) }
        if let lvl = listing.level { t.append(lvl) }
        return t
    }
}
