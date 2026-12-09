class_name MatchingService
extends RefCounted


static func score(dog: DogData, family: FamilyTemplate) -> Dictionary:
	var activity_match := 1.0 - absf(float(dog.traits.get("energy", 0.5)) * 100.0 - float(family.activity) * 25.0) / 100.0
	var experience_need := 1.0 if family.experience > 0 and family.tolerance > 0.3 else 0.75
	var trait_fit := float(dog.traits.get("affection", 0.5)) * family.tolerance
	var anxiety := float(dog.traits.get("anxiety", 0.2))
	var suitability := clampf(activity_match * 0.35 + experience_need * 0.25 + trait_fit * 0.25 + (1.0 - anxiety) * 0.15, 0.0, 1.0)
	return {"score": suitability, "percent": int(round(suitability * 100.0))}


static func match(dog: DogData, family: FamilyTemplate) -> Dictionary:
	var result := score(dog, family)
	var ok := float(result["score"]) >= 0.42
	if not ok:
		return {"ok": false, "score": result["score"], "error": &"poor_match"}
	return {"ok": true, "score": result["score"], "percent": result["percent"]}
