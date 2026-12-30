/// A coat. Sprites use role letters (see `Sprites`), and each breed says what colour a role is.
enum Breed: String, CaseIterable {
    case orange = "Orange Tabby", grey = "Grey Tabby", black = "Black", white = "White"
    case tuxedo = "Tuxedo", siamese = "Siamese", calico = "Calico"
    case brown = "Brown Tabby", tortie = "Tortoiseshell", blue = "Russian Blue"

    func color(_ role: Character) -> UInt32? { overrides[role] ?? Breed.fallback[role].flatMap { overrides[$0] } ?? Breed.shared[role] }

    /// Roles a breed doesn't mention take the colour of a more general one.
    private static let fallback: [Character: Character] = [
        "S": "O", "C": "O", "B": "O", "A": "O", "N": "O", "L": "O", "T": "O", "U": "D", "M": "W", "Q": "W",
    ]
    private static let shared: [Character: UInt32] = [
        "K": 0x3B2318, "E": 0x1E1410, "P": 0xF28C8C, "H": 0xF0476A, "X": 0xFFFFFF, "Z": 0x8FB8FF,
        "R": 0x4FA9AD, "V": 0x357B80, "Y": 0xF7E3C8,
        "F": 0xD8343F, "G": 0xF6C744, "J": 0x3C6FD1, "I": 0xFF9E80,
    ]

    private var overrides: [Character: UInt32] {
        switch self {
        case .orange: ["O": 0xF39A3D, "D": 0xC9691F, "S": 0xC9691F, "W": 0xFFEBCF]
        case .grey: ["K": 0x2B2E36, "O": 0x9AA3B0, "D": 0x646D7B, "S": 0x646D7B, "W": 0xECEFF3]
        // Dark coats get a lighter outline so they show up on a dark menu bar.
        case .black: ["K": 0x73738A, "O": 0x2A2A33, "D": 0x1B1B22, "W": 0x34343F, "E": 0xF5D547]
        case .white: ["K": 0x5A5560, "O": 0xFAF8F5, "D": 0xD5D0CC, "W": 0xFFFFFF, "E": 0x2F7FC1]
        case .tuxedo: ["K": 0x73738A, "O": 0x2A2A33, "D": 0x1B1B22, "W": 0xFFFFFF, "E": 0x8EDB5A]
        case .siamese: ["K": 0x3A2A24, "O": 0xF1E2C8, "D": 0x5A4035, "W": 0xF8EFDF, "A": 0x6B4C3F, "N": 0x8A6756,
                        "M": 0x6B4C3F, "L": 0x7A584A, "Q": 0x5A4035, "T": 0x6B4C3F, "E": 0x3FA9F5]
        case .calico: ["O": 0xFBF6EE, "D": 0xD9CFC2, "S": 0xFBF6EE, "C": 0xF09A40, "B": 0x3A3338, "W": 0xFFFFFF,
                       "T": 0xF09A40, "U": 0x3A3338]
        case .brown: ["K": 0x2E2018, "O": 0xA57B4F, "D": 0x5E4029, "S": 0x5E4029, "W": 0xE3C9A0, "E": 0x1E1410]
        case .tortie: ["K": 0x7A6A70, "O": 0x352C2E, "D": 0x231C1E, "S": 0xB5652A, "C": 0xD9822B, "B": 0xA85A26,
                       "W": 0x4A3A36, "E": 0xF5D547]
        case .blue: ["K": 0x2B3442, "O": 0x7F90A6, "D": 0x5E6E84, "W": 0x9AAABD, "E": 0x9BF08A]
        }
    }
}

/// Something worn at the neck.
enum Accessory: String, CaseIterable {
    case none = "None", collar = "Collar with Bell", bowTie = "Bow Tie", bandana = "Bandana"

    /// Seen from the front, hanging below the chin.
    var grid: [String] {
        switch self {
        case .none: []
        case .collar: ["KFFFFFK", ".KKGKK.", "...K..."]
        case .bowTie: ["KK...KK", "KJKKKJK", "KJJZJJK", "KJKKKJK", "KK...KK"]
        case .bandana: ["KFFFFFFFK", "KFXFFFXFK", ".KFFFFFK.", "..KFXFK..", "...KFK...", "....K...."]
        }
    }

    /// Peeking out behind the cheek, for poses with the chin too low to show anything under it.
    var sideGrid: [String] {
        switch self {
        case .none, .collar: []
        case .bowTie: ["KK..", "KJKK", "KJJZ", "KJKK", "KK.."]
        case .bandana: [".KKK", "KFFF", "KFXF", "KFFF", "KXFF", ".KKK"]
        }
    }
}

enum BedColor: String, CaseIterable {
    case teal = "Teal", rose = "Rose", navy = "Navy", moss = "Moss"

    /// Only the bed's own roles; everything else keeps its usual colour.
    func color(_ role: Character) -> UInt32? {
        let palette: [Character: UInt32] = switch self {
        case .teal: ["R": 0x4FA9AD, "V": 0x357B80, "Y": 0xF7E3C8]
        case .rose: ["R": 0xD9798F, "V": 0xA94E66, "Y": 0xFBE6E4]
        case .navy: ["R": 0x4A64A8, "V": 0x31457C, "Y": 0xDCE4F5]
        case .moss: ["R": 0x7E9A56, "V": 0x586F39, "Y": 0xF1EBCB]
        }
        return palette[role]
    }
}
