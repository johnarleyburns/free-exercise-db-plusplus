import XCTest
import FreeExerciseDBPlusPlus
@testable import FreeExerciseDBPlusPlusImages

final class ExerciseImagesTests: XCTestCase {
    func testEveryExerciseHasTwoPhotosAndACredit() throws {
        let db = try FEDatabase.bundled()
        XCTAssertEqual(db.count, 938)
        for id in db.exerciseIDs {
            XCTAssertTrue(ExerciseImages.hasImages(forExerciseId: id), id)
            XCTAssertEqual(ExerciseImages.imageURLs(forExerciseId: id).count, 2, id)
            let credit = try XCTUnwrap(ExerciseImages.credit(forExerciseId: id), id)
            XCTAssertFalse(credit.credit.isEmpty, id)
            XCTAssertFalse(credit.license.isEmpty, id)
        }
        XCTAssertEqual(ExerciseImages.exerciseIdsWithImages.count, 938)
    }

    func testAdditionsCarryTheirOwnLicenceAndAChangeNote() throws {
        XCTAssertEqual(ExerciseImages.additionCredits.count, 65)
        let sa = ExerciseImages.additionCredits.values.filter { $0.license.contains("BY-SA") }
        XCTAssertEqual(sa.count, 3)
        for credit in ExerciseImages.additionCredits.values {
            XCTAssertTrue(credit.modifications.contains("HEIC"))
            XCTAssertFalse(credit.licenseUrl.isEmpty)
        }
        XCTAssertEqual(ExerciseImages.additionCredits.values.filter(\.aiGenerated).count, 56)
        XCTAssertEqual(try XCTUnwrap(ExerciseImages.credit(forExerciseId: "Ab_Roller")).source,
                       "yuhonas/free-exercise-db")
    }

    func testUnknownIdsAreEmpty() {
        XCTAssertFalse(ExerciseImages.hasImages(forExerciseId: "No_Such"))
        XCTAssertTrue(ExerciseImages.imageURLs(forExerciseId: "").isEmpty)
        XCTAssertNil(ExerciseImages.credit(forExerciseId: "No_Such"))
    }
}
