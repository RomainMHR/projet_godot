extends Node
class_name Achievements

# Signal pour afficher le popup quand on gagne un succès
signal achievement_unlocked(achievement_name: String, description: String, icon: String)

var unlocked_achievements := []

# Dictionnaire qui contient tous les trophées possibles
var achievements := {
	"first_goal": {
		"name": "Premier But",
		"description": "Marquez votre premier but",
		"icon": "⚽",
		"unlocked": false
	},
	"hat_trick": {
		"name": "Triplé",
		"description": "Marquez 3 buts dans un match",
		"icon": "🎩",
		"unlocked": false
	},
	"speed_demon": {
		"name": "Démon de vitesse",
		"description": "Atteignez 100 km/h",
		"icon": "⚡",
		"unlocked": false
	},
	"winner": {
		"name": "Victorieux",
		"description": "Gagnez un match",
		"icon": "🏆",
		"unlocked": false
	},
	"comeback": {
		"name": "Remontada",
		"description": "Gagnez après avoir été mené",
		"icon": "🔥",
		"unlocked": false
	},
	"shutout": {
		"name": "Blanchissage",
		"description": "Gagnez sans encaisser de but",
		"icon": "🛡️",
		"unlocked": false
	},
	"five_goals": {
		"name": "Quintuplé",
		"description": "Marquez 5 buts dans un match",
		"icon": "🌟",
		"unlocked": false
	},
	"speedster": {
		"name": "Bolide",
		"description": "Atteignez 120 km/h",
		"icon": "💨",
		"unlocked": false
	}
}

# Variables pour compter ce qui se passe pendant le match
var goals_scored := 0
var max_speed := 0.0
var was_losing := false

# Appelé quand on marque un but
func add_goal():
	goals_scored += 1
	check_goal_achievements()

# Appelé à chaque frame pour vérifier la vitesse
func update_max_speed(speed: float):
	if speed > max_speed:
		max_speed = speed
		check_speed_achievements()

func set_was_losing():
	was_losing = true

# Vérifications à la fin du match
func check_match_end(did_win: bool, opponent_goals: int):
	if did_win and not achievements["winner"]["unlocked"]:
		unlock_achievement("winner")
	
	if did_win and was_losing and not achievements["comeback"]["unlocked"]:
		unlock_achievement("comeback")
	
	if did_win and opponent_goals == 0 and not achievements["shutout"]["unlocked"]:
		unlock_achievement("shutout")

# Vérifications des buts
func check_goal_achievements():
	if goals_scored >= 1 and not achievements["first_goal"]["unlocked"]:
		unlock_achievement("first_goal")
	
	if goals_scored >= 3 and not achievements["hat_trick"]["unlocked"]:
		unlock_achievement("hat_trick")
		
	if goals_scored >= 5 and not achievements["five_goals"]["unlocked"]:
		unlock_achievement("five_goals")

# Vérifications de la vitesse
func check_speed_achievements():
	if max_speed >= 100 and not achievements["speed_demon"]["unlocked"]:
		unlock_achievement("speed_demon")
		
	if max_speed >= 120 and not achievements["speedster"]["unlocked"]:
		unlock_achievement("speedster")

# Fonction générique pour débloquer un succès
func unlock_achievement(id: String):
	if achievements.has(id) and not achievements[id]["unlocked"]:
		achievements[id]["unlocked"] = true
		unlocked_achievements.append(id)
		# J'envoie le signal pour que l'interface affiche le popup
		achievement_unlocked.emit(
			achievements[id]["name"], 
			achievements[id]["description"],
			achievements[id]["icon"]
		)

func get_unlocked_count() -> int:
	return unlocked_achievements.size()

func get_total_count() -> int:
	return achievements.size()

func reset_match_stats():
	goals_scored = 0
	max_speed = 0.0
	was_losing = false
