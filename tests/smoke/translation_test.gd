extends GdUnitTestSuite
## Smoke test of the translation setup: keys of translations/strings.csv resolve per
## locale, and a locale without translations falls back to zh_TW
## (project.godot, internationalization/locale/fallback).

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_english_key_resolves() -> void:
	TranslationServer.set_locale("en")
	assert_str(tr("ui.common.ok")).is_equal("OK")


func test_chinese_key_resolves() -> void:
	TranslationServer.set_locale("zh_TW")
	assert_str(tr("ui.common.ok")).is_equal("\u78ba\u5b9a")


func test_missing_locale_falls_back_to_chinese() -> void:
	TranslationServer.set_locale("fr")
	assert_str(tr("ui.common.ok")).is_equal("\u78ba\u5b9a")
