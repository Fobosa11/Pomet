class_name TrainingService
extends RefCounted


static func train(dog: DogData, command: CommandDef, method: StringName, day: int) -> Dictionary:
	if dog.stage(day) < DogData.Stage.TEEN and method != &"social":
		return {"ok": false, "error": &"stage"}
	if dog.energy < 15.0:
		return {"ok": false, "error": &"energy"}

	var skill := float(dog.skills.get(String(command.id), 0.0))
	var trainability := float(dog.traits.get("trainability", 0.5))
	var gain := (8.0 + trainability * 10.0) / float(maxi(1, command.difficulty))

	match method:
		&"reward":
			gain *= 1.0
			dog.bond = clampf(dog.bond + 4.0, 0.0, 100.0)
			dog.mood = clampf(dog.mood + 3.0, 0.0, 100.0)
		&"clicker":
			gain *= 1.15
			dog.stress = clampf(dog.stress - 2.0, 0.0, 100.0)
		&"pressure":
			gain *= 1.25
			dog.stress = clampf(dog.stress + 10.0, 0.0, 100.0)
			dog.bond = clampf(dog.bond - 3.0, 0.0, 100.0)
		&"social":
			gain *= 0.75
			dog.bond = clampf(dog.bond + 7.0, 0.0, 100.0)

	skill = clampf(skill + gain, 0.0, 100.0)
	dog.skills[String(command.id)] = skill
	dog.energy = clampf(dog.energy - 18.0, 0.0, 100.0)
	dog.mood = clampf(dog.mood - (4.0 if method == &"pressure" else 1.0), 0.0, 100.0)
	dog.flags["trained_day"] = day
	return {"ok": true, "skill": int(round(skill)), "gain": int(round(gain)), "method": method}
