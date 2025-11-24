import Foundation

struct ListingOut: Identifiable, Codable {
    let id: Int
    let tutorId: Int?
    let title: String
    let description: String?
    let subject: String?
    let level: String?
    let pricePerHour: Double?
    let city: String?
    let isPublished: Bool?
    let createdAt: Date?
    let photoUrl: String?
    let role: String?

    // MARK: - Helpers (Восстанавливаем пропавшие свойства)
    
    var isTutor: Bool { role == "tutor" }
    
    var isStudent: Bool { role == "student" }
    
    var roleDisplay: String? {
        switch role {
        case "tutor": return "Korepetytor"
        case "student": return "Uczeń"
        default: return nil
        }
    }

    // Совместимость имен (чтобы старый UI не ломался)
    var tutor_id: Int? { tutorId }
    var price_per_hour: Double? { pricePerHour }
    
    var photoURL: URL? {
        guard let s = photoUrl, !s.isEmpty else { return nil }
        return URL(string: s)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case tutorId = "tutor_id"
        case title
        case description
        case subject
        case level
        case pricePerHour = "price_per_hour"
        case city
        case isPublished = "is_published"
        case createdAt = "created_at"
        case photoUrl = "photo_url"
        case role
    }
}
