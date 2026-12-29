import Foundation

/// Licence and credit for one exercise's two photographs.
public struct ExerciseImageCredit: Sendable, Codable, Hashable {
    public let source: String
    public let sourceUrl: String
    public let license: String
    public let licenseUrl: String
    /// Ready-to-display credit line.
    public let credit: String
    /// Changes made to the original asset, as CC BY-SA requires.
    public let modifications: String
    /// `exact`, `close` or `approximate` for DB++ additions; nil for upstream photos.
    public let matchLevel: String?
    public let matchNote: String?
    /// True for AI-generated illustrations (not reviewed by a qualified coach).
    public let aiGenerated: Bool

    private enum CodingKeys: String, CodingKey {
        case source, sourceUrl, license, licenseUrl, credit, modifications
        case matchLevel, matchNote, aiGenerated
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
        sourceUrl = try c.decodeIfPresent(String.self, forKey: .sourceUrl) ?? ""
        license = try c.decodeIfPresent(String.self, forKey: .license) ?? ""
        licenseUrl = try c.decodeIfPresent(String.self, forKey: .licenseUrl) ?? ""
        credit = try c.decodeIfPresent(String.self, forKey: .credit) ?? ""
        modifications = try c.decodeIfPresent(String.self, forKey: .modifications) ?? ""
        matchLevel = try c.decodeIfPresent(String.self, forKey: .matchLevel)
        matchNote = try c.decodeIfPresent(String.self, forKey: .matchNote)
        aiGenerated = try c.decodeIfPresent(Bool.self, forKey: .aiGenerated) ?? false
    }
}

/// Bundled start/end photographs for all 938 Free Exercise DB++ exercises, as
/// HEIC (`0.heic` start, `1.heic` end), keyed by `exerciseId`. About 36 MB, so
/// link this product only into targets that show the photos (not the Watch).
public enum ExerciseImages {
    private struct Credits: Decodable {
        let upstream: ExerciseImageCredit
        let additions: [String: ExerciseImageCredit]
    }

    private static let credits: Credits? = {
        guard let url = Bundle.module.url(forResource: "credits", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Credits.self, from: data)
    }()

    /// Exercise IDs that have a bundled start photo. Built once.
    public static let exerciseIdsWithImages: Set<String> = {
        guard let root = Bundle.module.resourceURL?
            .appendingPathComponent("ExerciseImages", isDirectory: true),
              let names = try? FileManager.default.contentsOfDirectory(atPath: root.path)
        else { return [] }
        return Set(names.filter {
            FileManager.default.fileExists(
                atPath: root.appendingPathComponent($0).appendingPathComponent("0.heic").path)
        })
    }()

    public static func hasImages(forExerciseId id: String) -> Bool {
        exerciseIdsWithImages.contains(id)
    }

    /// Start then end photo URLs; empty for an unknown ID.
    public static func imageURLs(forExerciseId id: String) -> [URL] {
        guard !id.isEmpty else { return [] }
        return [0, 1].compactMap {
            Bundle.module.url(forResource: "\($0)", withExtension: "heic",
                              subdirectory: "ExerciseImages/\(id)")
        }
    }

    /// Credit to show beside the photos; nil when the ID has no bundled photos.
    public static func credit(forExerciseId id: String) -> ExerciseImageCredit? {
        guard hasImages(forExerciseId: id), let credits else { return nil }
        return credits.additions[id] ?? credits.upstream
    }

    /// Every DB++ addition with its own non-upstream credit.
    public static var additionCredits: [String: ExerciseImageCredit] { credits?.additions ?? [:] }
}
