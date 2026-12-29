# Exercise images

Start and end photographs (`<exerciseId>/0.heic`, `<exerciseId>/1.heic`) for all
938 exercises, bundled by the `FreeExerciseDBPlusPlusImages` Swift product.

- 873 upstream sets come from [yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db)
  (Unlicense). The upstream licensing caveat in the main README still applies.
- 65 DB++ additions are CC0 1.0 or CC BY-SA 4.0, credited per exercise in
  `credits.json` and [docs/IMAGE-CREDITS.md](../docs/IMAGE-CREDITS.md). 56 of
  them are AI-generated illustrations that no qualified coach has reviewed.
- Every file was re-encoded from JPEG to HEIC for the package; that change is
  recorded in each credit's `modifications`.

Use `ExerciseImages.credit(forExerciseId:)` to show the right credit beside a
photo, or list `ExerciseImages.additionCredits` on a credits screen.
