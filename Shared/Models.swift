import Foundation
import SwiftUI

/// Represents a single to-do item stored in ultra-compact JSON.
struct TodoItem: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var isDone: Bool
    var isPinned: Bool
    var createdAt: Date
    var completedAt: Date?
    /// Optional target day. Defaults to the day the item was created.
    var dueDate: Date

    init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool = false,
        isPinned: Bool = false,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        dueDate: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.dueDate = dueDate ?? createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, isDone, isPinned, createdAt, completedAt, dueDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        isDone = try c.decode(Bool.self, forKey: .isDone)
        isPinned = try c.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
        dueDate = try c.decodeIfPresent(Date.self, forKey: .dueDate) ?? createdAt
    }

    /// Number of full calendar days overdue relative to `referenceDate`.
    func overdueDays(asOf referenceDate: Date = Date(), calendar: Calendar = .current) -> Int {
        guard !isDone else { return 0 }
        let dueStart = calendar.startOfDay(for: dueDate)
        let todayStart = calendar.startOfDay(for: referenceDate)
        let diff = calendar.dateComponents([.day], from: dueStart, to: todayStart).day ?? 0
        return max(0, diff)
    }

    func isOverdue(thresholdDays: Int = 1, asOf referenceDate: Date = Date()) -> Bool {
        overdueDays(asOf: referenceDate) >= max(1, thresholdDays)
    }
}

/// Dynamic Island border & indicator state.
enum IslandStatus: String, Codable, Hashable {
    case allDone   // Thin green border
    case pending   // Thin red border
    case overdue   // Thin red border + gentle pulsing indicator
}

/// Soft neutral / achromatic theme palettes designed to gently separate
/// "할 일들" (Left) and "한 일들" (Right) without visual harshness.
enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case warmPaper
    case mistGray
    case softCharcoal
    case cloudWhite
    case sandNeutral

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .warmPaper: return "따뜻한 종이"
        case .mistGray: return "안개 회색"
        case .softCharcoal: return "부드러운 차콜"
        case .cloudWhite: return "클라우드 화이트"
        case .sandNeutral: return "모래 무채색"
        }
    }

    var isDark: Bool {
        self == .softCharcoal
    }

    var canvasBackground: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xF5F3EF)
        case .mistGray: return Color(hex: 0xF0F2F4)
        case .softCharcoal: return Color(hex: 0x191A1C)
        case .cloudWhite: return Color(hex: 0xF8F8F9)
        case .sandNeutral: return Color(hex: 0xF2EFEA)
        }
    }

    /// Left column ("할 일들") background — slightly brighter & crisper focus.
    var todoColumnBackground: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xFAF9F6)
        case .mistGray: return Color(hex: 0xF6F7F9)
        case .softCharcoal: return Color(hex: 0x202225)
        case .cloudWhite: return Color(hex: 0xFFFFFF)
        case .sandNeutral: return Color(hex: 0xF8F6F2)
        }
    }

    /// Right column ("한 일들") background — subtly deeper muted tone for clear distinction.
    var doneColumnBackground: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xECE9E3)
        case .mistGray: return Color(hex: 0xE6E9ED)
        case .softCharcoal: return Color(hex: 0x151618)
        case .cloudWhite: return Color(hex: 0xEFEFF2)
        case .sandNeutral: return Color(hex: 0xE8E3DC)
        }
    }

    var todoCardBackground: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xFFFFFF)
        case .mistGray: return Color(hex: 0xFFFFFF)
        case .softCharcoal: return Color(hex: 0x2A2C30)
        case .cloudWhite: return Color(hex: 0xFBFBFD)
        case .sandNeutral: return Color(hex: 0xFFFFFF)
        }
    }

    var doneCardBackground: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xE2DFD8)
        case .mistGray: return Color(hex: 0xDCE0E5)
        case .softCharcoal: return Color(hex: 0x1D1E21)
        case .cloudWhite: return Color(hex: 0xE5E6EA)
        case .sandNeutral: return Color(hex: 0xDED9D0)
        }
    }

    var primaryText: Color {
        switch self {
        case .warmPaper: return Color(hex: 0x262421)
        case .mistGray: return Color(hex: 0x20242A)
        case .softCharcoal: return Color(hex: 0xECEEF1)
        case .cloudWhite: return Color(hex: 0x1C1D20)
        case .sandNeutral: return Color(hex: 0x2A2622)
        }
    }

    var secondaryText: Color {
        switch self {
        case .warmPaper: return Color(hex: 0x76716A)
        case .mistGray: return Color(hex: 0x6B727D)
        case .softCharcoal: return Color(hex: 0x8E939B)
        case .cloudWhite: return Color(hex: 0x70737B)
        case .sandNeutral: return Color(hex: 0x7B746B)
        }
    }

    var dividerColor: Color {
        switch self {
        case .warmPaper: return Color(hex: 0xD8D3CA)
        case .mistGray: return Color(hex: 0xD1D6DC)
        case .softCharcoal: return Color(hex: 0x33363B)
        case .cloudWhite: return Color(hex: 0xDCDDE2)
        case .sandNeutral: return Color(hex: 0xD4CEC5)
        }
    }

    var accentButtonBackground: Color {
        switch self {
        case .softCharcoal: return Color(hex: 0xE5E7EB)
        default: return Color(hex: 0x242528)
        }
    }

    var accentButtonForeground: Color {
        switch self {
        case .softCharcoal: return Color(hex: 0x17181A)
        default: return Color(hex: 0xFFFFFF)
        }
    }

    var previewSwatches: [Color] {
        [todoColumnBackground, doneColumnBackground, accentButtonBackground]
    }
}

/// Built-in iOS system font designs (0 KB bundled font overhead).
enum FontChoice: String, CaseIterable, Identifiable, Codable {
    case system
    case rounded
    case serif
    case monospaced

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "기본 산세리프"
        case .rounded: return "부드러운 둥근체"
        case .serif: return "단정한 명조체"
        case .monospaced: return "깔끔한 고정폭"
        }
    }

    var swiftUIDesign: Font.Design {
        switch self {
        case .system: return .default
        case .rounded: return .rounded
        case .serif: return .serif
        case .monospaced: return .monospaced
        }
    }
}

enum FontSizeScale: String, CaseIterable, Identifiable, Codable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .small: return "작게"
        case .medium: return "보통"
        case .large: return "크게"
        }
    }

    var bodySize: CGFloat {
        switch self {
        case .small: return 13
        case .medium: return 15
        case .large: return 17
        }
    }

    var headerSize: CGFloat {
        switch self {
        case .small: return 13
        case .medium: return 14
        case .large: return 16
        }
    }
}

/// User-customizable app & Dynamic Island preferences.
struct AppSettings: Codable, Equatable {
    var theme: AppTheme = .warmPaper
    var fontChoice: FontChoice = .system
    var fontSize: FontSizeScale = .medium
    var liveActivityEnabled: Bool = true
    var overdueDaysThreshold: Int = 1
    var subtleOverduePulse: Bool = true
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    static let statusGreen = Color(hex: 0x34C759)
    static let statusRed = Color(hex: 0xFF3B30)
}
