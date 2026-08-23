class_name CharacterRole
extends RefCounted

enum Type {
	TANK,
	MELEE,
	HEALER,
	ARCHER,
	MAGE,
}


static func get_display_name_key(role: Type) -> StringName:
	match role:
		Type.TANK:
			return &"ROLE_TANK"
		Type.MELEE:
			return &"ROLE_MELEE"
		Type.HEALER:
			return &"ROLE_HEALER"
		Type.ARCHER:
			return &"ROLE_ARCHER"
		Type.MAGE:
			return &"ROLE_MAGE"
	return &"ROLE_UNKNOWN"


static func get_reposition_cooldown(role: Type) -> float:
	match role:
		Type.TANK:
			return 6.0
		Type.MELEE:
			return 4.0
		Type.ARCHER:
			return 3.0
	return 4.0
