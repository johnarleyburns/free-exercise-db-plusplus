package com.fedbpp

import java.io.File
import java.io.InputStream
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import java.text.Normalizer
import java.util.Locale

class ValidationException(message: String): IllegalArgumentException(message)
class ExerciseNotFoundException(id: String): NoSuchElementException("Exercise not found: $id")

internal val fedbppJson = Json { ignoreUnknownKeys = true; explicitNulls = false; encodeDefaults = true }
// Canonical engine output omits optional null fields while retaining declared
// defaults. Raw JsonElement-backed documents still preserve missing vs null.
internal val apiJson = Json { ignoreUnknownKeys = true; explicitNulls = true; encodeDefaults = true }

data class EquipmentItem(
    val labels: Map<String, String> = emptyMap(),
    val aliases: List<String> = emptyList(),
    val implies: List<String> = emptyList()
)

class EquipmentRegistry private constructor(val items: Map<String, EquipmentItem>) {
    private val exact = mutableMapOf<String, String>()
    private val variants = mutableMapOf<String, MutableSet<String>>()
    private val localized = mutableMapOf<String, MutableSet<String>>()

    init {
        for ((identifier, item) in items) {
            val phrases = listOf(identifier.replace("_", " "), item.labels["en"] ?: "") + item.aliases
            for (phrase in phrases) {
                val folded = normalizeEquipment(phrase)
                if (folded.isEmpty()) continue
                val previous = exact[folded]
                exact[folded] = if (previous != null && previous != identifier) "" else identifier
                for (variant in equipmentVariants(phrase)) {
                    val existing = exact[variant]
                    if (existing != null && existing != identifier) continue
                    variants.getOrPut(variant) { mutableSetOf() }.add(identifier)
                }
            }
        }
        for ((identifier, item) in items) for ((locale, label) in item.labels) {
            if (locale == "en") continue
            val folded = normalizeEquipment(label)
            if (folded.isEmpty()) continue
            if (exact[folded] != null && exact[folded] != identifier) continue
            localized.getOrPut(folded) { mutableSetOf() }.add(identifier)
        }
    }

    fun canonical(value: String): String? {
        val folded = normalizeEquipment(value)
        exact[folded]?.takeIf { it.isNotEmpty() }?.let { return it }
        variants[folded]?.singleOrNull()?.let { return it }
        localized[folded]?.singleOrNull()?.let { return it }
        val compact = folded.replace(" ", "")
        val matches = exact.filter { (key, id) -> id.isNotEmpty() && key.replace(" ", "") == compact }.values.toSet()
        return matches.singleOrNull()
    }

    fun label(identifier: String, locale: Locale = Locale.getDefault()): String? {
        val item = items[identifier] ?: return null
        val requested = locale.toLanguageTag()
        item.labels[requested]?.let { return it }
        item.labels.entries.firstOrNull { it.key.substringBefore("-") == locale.language }?.let { return it.value }
        return item.labels["en"] ?: identifier
    }

    fun resolveAvailable(values: Set<String>): Set<String> {
        val available = mutableSetOf<String>()
        for (value in values) {
            var pending = canonical(value)?.let { mutableListOf(it) } ?: continue
            while (pending.isNotEmpty()) {
                val current = pending.removeAt(pending.lastIndex)
                if (!available.add(current)) continue
                pending.addAll(items[current]?.implies ?: emptyList())
            }
        }
        return available
    }

    fun satisfies(required: List<String>, available: Set<String>): Boolean =
        resolveAvailable(available).containsAll(required)

    companion object {
        fun fromMetadata(metadata: Map<String, kotlinx.serialization.json.JsonElement>): EquipmentRegistry? {
            val catalog = metadata["equipment"] as? JsonObject ?: return null
            val rawItems = catalog["items"] as? JsonObject ?: return null
            val parsed = rawItems.mapNotNull { (identifier, value) ->
                val objectValue = value as? JsonObject ?: return@mapNotNull null
                val labels = (objectValue["labels"] as? JsonObject)?.mapNotNull { (locale, label) ->
                    (label as? JsonPrimitive)?.contentOrNull?.let { locale to it }
                }?.toMap() ?: emptyMap()
                val aliases = (objectValue["aliases"] as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.contentOrNull } ?: emptyList()
                val implies = (objectValue["implies"] as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.contentOrNull } ?: emptyList()
                identifier to EquipmentItem(labels, aliases, implies)
            }.toMap()
            return if (parsed.isEmpty()) null else EquipmentRegistry(parsed)
        }
    }
}

private fun normalizeEquipment(value: String): String = Normalizer.normalize(value, Normalizer.Form.NFKC)
    .replace("&", " and ")
    .lowercase(Locale.ROOT)
    .replace("[^\\p{L}\\p{N}]+".toRegex(), " ")
    .trim()
    .replace("\\s+".toRegex(), " ")

private fun equipmentVariants(value: String): Set<String> {
    val folded = normalizeEquipment(value)
    if (folded.isEmpty()) return emptySet()
    val result = mutableSetOf(folded, folded.replace(" ", ""), folded.replace(" ", "-"))
    if (folded.endsWith("s") && folded.length > 3) result.add(folded.dropLast(1)) else result.add(folded + "s")
    return result
}

class Database private constructor(private val document: DatabaseDocument) {
    val metadata get() = document.metadata
    val size get() = document.exercises.size
    val exerciseIds get() = document.exercises.keys.toSet()
    /** Stable DB++ exercise view for native analysis and planning. */
    val exercises get() = document.exercises.toSortedMap()
    val equipment: EquipmentRegistry? by lazy { EquipmentRegistry.fromMetadata(metadata) }
    val equipmentVocabulary get() = document.exercises.values.mapNotNull { it.source["equipment"]?.jsonPrimitive?.contentOrNull }.toSet()
    val requiredEquipmentVocabulary get() = document.exercises.values.flatMap { it.requiredSetup }.toSet()
    fun getExercise(id: String): Exercise = document.exercises[id] ?: throw ExerciseNotFoundException(id)
    fun normalizeEquipment(value: String): String? = equipment?.canonical(value)
    fun equipmentLabel(identifier: String, locale: Locale = Locale.getDefault()): String? = equipment?.label(identifier, locale)
    fun findExercises(
        query: String,
        locale: Locale = Locale.getDefault(),
        availableEquipment: Set<String>? = null,
        includePartial: Boolean = false
    ): List<Exercise> {
        val needle = searchable(query)
        val matches = document.exercises.values.filter { exercise ->
            val values = listOf(exercise.exerciseId, exercise.preferredName(locale)) + exercise.aliases(locale) +
                listOf(exercise.source["name"]?.jsonPrimitive?.contentOrNull ?: "")
            values.any { searchable(it).contains(needle) }
        }.sortedBy { it.exerciseId }
        return availableEquipment?.let { filterByAvailableEquipment(matches, it, includePartial) } ?: matches
    }
    fun exercisesForAvailableEquipment(availableEquipment: Set<String>, includePartial: Boolean = false): List<Exercise> =
        filterByAvailableEquipment(document.exercises.values.sortedBy { it.exerciseId }, availableEquipment, includePartial)
    fun recommendExercises(
        availableEquipment: Set<String>,
        muscle: String? = null,
        pattern: String? = null,
        category: String? = null,
        limit: Int? = null,
        volumeEligible: Boolean = false
    ): List<Exercise> {
        val available = equipment?.resolveAvailable(availableEquipment) ?: availableEquipment
        val candidates = document.exercises.values.filter { exercise ->
            if (!available.containsAll(exercise.requiredSetup)) return@filter false
            if (volumeEligible && !exercise.annotation.volumeEligible) return@filter false
            if (muscle != null && muscle !in exercise.annotation.direct && muscle !in exercise.annotation.indirect && muscle !in exercise.annotation.stabilizers) return@filter false
            if (pattern != null && pattern !in exercise.annotation.patterns) return@filter false
            if (category != null && exercise.source["category"]?.jsonPrimitive?.contentOrNull != category) return@filter false
            true
        }.sortedWith(compareBy({ it.requiredSetup.size }, { it.exerciseId }))
        return if (limit != null) candidates.take(limit.coerceAtLeast(0)) else candidates
    }
    private fun filterByAvailableEquipment(values: Collection<Exercise>, availableEquipment: Set<String>, includePartial: Boolean): List<Exercise> {
        val available = equipment?.resolveAvailable(availableEquipment) ?: availableEquipment
        return values.filter { exercise ->
            val required = exercise.requiredSetup.toSet()
            required.all { it in available } || (includePartial && required.any { it in available })
        }
    }
    fun exercisesForMuscle(muscle: String): List<Exercise> = document.exercises.values.filter { muscle in it.annotation.direct || muscle in it.annotation.indirect }.sortedBy { it.exerciseId }
    /** Return an immutable database view with explicit metadata overrides. */
    fun withSetCredits(credits: JsonObject): Database = Database(DatabaseDocument(document.metadata + ("setCredits" to credits), document.exercises))
    companion object {
        fun load(file: File): Database = file.inputStream().use(::load)
        fun load(input: InputStream): Database = try { Database(fedbppJson.decodeFromString(DatabaseDocument.serializer(), input.reader().readText())) } catch (e: Exception) { throw ValidationException("Unable to decode database: ${e.message}") }
        fun fromJson(json: String): Database = load(json.byteInputStream())
        fun bundled(): Database = Database::class.java.classLoader.getResourceAsStream("free-exercise-db-plusplus.json")
            ?.use(::load) ?: throw ValidationException("bundled database resource is missing")
    }
}

private fun searchable(value: String): String = Normalizer.normalize(value, Normalizer.Form.NFKD)
    .replace("\\p{M}".toRegex(), "")
    .lowercase(Locale.ROOT)
    .replace("\\s+".toRegex(), " ")
    .trim()

fun loadRelationships(file: File): ExerciseRelationships = file.inputStream().use { input ->
    try { fedbppJson.decodeFromString(ExerciseRelationships.serializer(), input.reader().readText()) }
    catch (e: Exception) { throw ValidationException("Unable to decode relationships: ${e.message}") }
}
fun loadRelationships(input: InputStream): ExerciseRelationships = try {
    fedbppJson.decodeFromString(ExerciseRelationships.serializer(), input.reader().readText())
} catch (e: Exception) { throw ValidationException("Unable to decode relationships: ${e.message}") }
fun bundledRelationships(): ExerciseRelationships = ExerciseRelationships::class.java.classLoader.getResourceAsStream("exercise-relationships.json")
    ?.use(::loadRelationships) ?: throw ValidationException("bundled relationships resource is missing")
fun ExerciseRelationships.familyFor(exerciseId: String): ExerciseFamily? = relationships.firstOrNull { it.sourceExerciseId == exerciseId && it.relationship == "member_of_family" }?.let { families[it.familyId] }
fun ExerciseRelationships.members(familyId: String): List<String> = relationships.filter { it.familyId == familyId && it.relationship == "member_of_family" }.map { it.sourceExerciseId }.sorted()
fun ExerciseRelationships.variantDimensions(exerciseId: String): Map<String, kotlinx.serialization.json.JsonElement> = relationships
    .firstOrNull { it.sourceExerciseId == exerciseId && it.relationship == "member_of_family" }?.dimensions ?: emptyMap()

fun Workout.validate() {
    if (schemaVersion !in setOf("0.2.0", "0.3.0")) throw ValidationException("unsupported workout schema: $schemaVersion")
    if (sessionId.isBlank()) throw ValidationException("sessionId must not be blank")
    if (startTime.isBlank()) throw ValidationException("startTime must not be blank")
    exercises.forEach { observation ->
        if (observation.exerciseId.isNullOrBlank() && observation.exerciseName.isNullOrBlank()) throw ValidationException("exercise observation requires exerciseId or exerciseName")
        if (observation.order < 1) throw ValidationException("exercise order must be positive")
        observation.sets.forEach { if ((it.setNumber ?: 1) < 1) throw ValidationException("setNumber must be positive") }
    }
}

fun Workout.Companion.load(file: File, validate: Boolean = true): Workout = file.inputStream().use { load(it, validate) }
fun Workout.Companion.load(input: InputStream, validate: Boolean = true): Workout = fedbppJson.decodeFromString(Workout.serializer(), input.reader().readText()).also { if (validate) it.validate() }

fun Workout.migrate(): Workout {
    if (schemaVersion == "0.2.0") return this
    if (!schemaVersion.startsWith("0.1.")) throw ValidationException("unsupported workout schema: $schemaVersion")
    return copy(schemaVersion = "0.2.0", exercises = exercises.map { it.copy(laterality = if (it.laterality == "unspecified") "unspecified" else it.laterality) })
}

fun Workout.effectiveSets(database: Database): Map<String, Double> {
    val totals = mutableMapOf<String, Double>()
    exercises.forEach { observation ->
        val exercise = observation.exerciseId?.let { runCatching { database.getExercise(it) }.getOrNull() } ?: return@forEach
        if (!exercise.annotation.volumeEligible) return@forEach
        val countedTypes = setOf("working", "backoff", "amrap", "drop", "cluster", "rest_pause", "assisted")
        val sets = observation.sets.count { it.completed && it.setType in countedTypes }.toDouble()
        val credits = database.metadata["setCredits"]?.jsonObject
        fun credit(role: String, fallback: Double) = credits?.get(role)?.jsonPrimitive?.doubleOrNull ?: fallback
        exercise.annotation.direct.forEach { totals[it] = (totals[it] ?: 0.0) + sets * credit("direct", 1.0) }
        exercise.annotation.indirect.forEach { totals[it] = (totals[it] ?: 0.0) + sets * credit("indirect", 0.5) }
        exercise.annotation.stabilizers.forEach { totals[it] = (totals[it] ?: 0.0) + sets * credit("stabilizer", 0.0) }
    }
    return totals.toSortedMap()
}
