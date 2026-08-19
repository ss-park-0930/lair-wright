class_name DamageResolver
extends RefCounted

var _critical_resolver: CriticalResolver


func _init(critical_resolver: CriticalResolver) -> void:
	assert(critical_resolver != null, "critical resolver is required")
	_critical_resolver = critical_resolver


func resolve(request: DamageRequest, critical_state: CriticalState = null) -> DamageResult:
	assert(request != null, "damage request is required")
	var final_damage := request.get_base_damage() * request.get_post_resistance_multiplier()
	var is_critical_hit := false
	if request.can_critical():
		assert(critical_state != null, "critical state is required for critical-capable damage")
		is_critical_hit = _critical_resolver.resolve(critical_state)
		if is_critical_hit:
			final_damage *= critical_state.get_profile().get_damage_multiplier()
	return DamageResult.new(final_damage, is_critical_hit)
