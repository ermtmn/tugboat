class_name Loc
## Dil ve ülke. Çeviriler locale/strings.csv (anahtar = Türkçe metin).
## Varsayılan: cihaz bölgesi Türkiye (ya da dil Türkçe) ise TR, değilse EN.

const LANGS := ["tr", "en"]

static func t(s: String) -> String:
	return TranslationServer.translate(s)

## Türkçe büyük harf (i → İ) doğru olsun
static func up(s: String) -> String:
	if TranslationServer.get_locale().begins_with("tr"):
		s = s.replace("i", "İ")
	return s.to_upper()

## Cihazın ülke kodu (küçük harf, ör. "tr", "de"); bilinmiyorsa dilden tahmin
static func device_country() -> String:
	var loc := OS.get_locale()                    # ör. "tr_TR", "en_US", "de"
	var parts := loc.replace("-", "_").split("_")
	for i in range(1, parts.size()):
		if parts[i].length() == 2:
			return parts[i].to_lower()
	var lang := OS.get_locale_language()
	var by_lang := {"tr": "tr", "en": "us", "de": "de", "fr": "fr", "es": "es", "it": "it", "ru": "ru", "ja": "jp", "ko": "kr",
		"zh": "cn", "pt": "br", "nl": "nl", "ar": "sa", "pl": "pl", "sv": "se", "el": "gr", "az": "az"}
	return by_lang.get(lang, "us")

static func default_lang() -> String:
	return "tr" if device_country() == "tr" else "en"

static func apply(lang: String) -> void:
	TranslationServer.set_locale(lang if lang in LANGS else default_lang())

static func flag_texture(country: String) -> Texture2D:
	var p := "res://assets/flags/%s.png" % country
	if ResourceLoader.exists(p):
		return load(p)
	return load("res://assets/flags/tr.png")
