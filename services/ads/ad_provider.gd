@abstract class_name AdProvider
extends Node
## Interface to an ad system (docs/services/advertising.md#provider-interface).
## Signals are emitted on the main thread and never inside the call that causes them.
## The provider holds at most one ad; a result of an ad or load given up by load_ad or
## release_ad is dropped without a signal. A failure is a signal, never an error.

enum ConsentStatus { UNKNOWN, REQUIRED, NOT_REQUIRED, OBTAINED }

signal consent_updated(success: bool)
signal consent_form_loaded(success: bool)
signal consent_form_closed(success: bool)
## False: it could not open.
signal privacy_options_closed(success: bool)
signal initialized(success: bool)
signal ad_loaded
signal ad_load_failed(reason: String)
signal ad_opened
signal ad_closed
signal ad_open_failed(reason: String)

@abstract func update_consent() -> void

@abstract func consent_status() -> ConsentStatus

## True if unknown.
@abstract func privacy_options_required() -> bool

@abstract func load_consent_form() -> void

@abstract func show_consent_form() -> void

@abstract func show_privacy_options() -> void

@abstract func initialize() -> void

## Releases the previous ad first.
@abstract func load_ad() -> void

@abstract func show_ad() -> void

## Does nothing without an ad.
@abstract func release_ad() -> void
