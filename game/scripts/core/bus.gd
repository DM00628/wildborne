extends Node
## Global signal hub. Systems talk through these instead of holding references.
signal toast(text: String, kind: String)
signal objective_changed
signal needs_changed
signal weather_changed(kind: String)
signal hour_passed(hour: int)
signal dialogue_requested(npc_id: String)
signal inventory_changed
signal region_entered(id: String)
signal story_event(kind: String)
signal npc_said(npc_id: String, text: String)
signal player_hurt
signal player_fainted
signal settings_changed
signal allegiance_changed
