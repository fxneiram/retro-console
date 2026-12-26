class_name AppServices
extends RefCounted
## The services that App creates once and hands to Shell and GameSession. A holder
## without logic (docs/architecture/data-models.md#appservices-refcounted, ADR-0004).

var local_store: LocalStore
var settings: Settings
var records: Records
var diagnostics: Diagnostics
var audio: AudioService
var ads: AdsService
var registry: GameRegistry
var seeds: SeedSource


func _init(
	p_local_store: LocalStore,
	p_settings: Settings,
	p_records: Records,
	p_diagnostics: Diagnostics,
	p_audio: AudioService,
	p_ads: AdsService,
	p_registry: GameRegistry,
	p_seeds: SeedSource,
) -> void:
	local_store = p_local_store
	settings = p_settings
	records = p_records
	diagnostics = p_diagnostics
	audio = p_audio
	ads = p_ads
	registry = p_registry
	seeds = p_seeds
