# Inspect and snapshot status

In Inspect, GearLens uses the other character's class, equipment and active talents. A Marksmanship hunter is evaluated as MM once that spec is known. While talents load, usable profiles of the target's class can show estimates based on available gear and reference talents. Personal cap-based gem advice waits for validated context.

U means a validated snapshot from this session, C means a cached snapshot with its original timestamp, and M means no usable snapshot. U describes the moment of inspection. A character can change gear afterwards. A cached result does not become current just because a tooltip opens.

InspectData owns the request queue. Manual Inspect takes priority. A visible player tooltip can request the displayed character when eligible. Range, combat, unavailable item data and incomplete talents can delay the result. Let the native Inspect complete before checking the new score.
