class_name NameFilter
## Sıralama adı kuralları: 3–16 karakter, harf/rakam/boşluk/_/-, basit kelime filtresi.

const ALLOWED := "abcçdefgğhıijklmnoöprsştuüvyzqwxABCÇDEFGĞHIJKLMNOÖPRSŞTUÜVYZQWX0123456789 _-"
## kısa kökler yalnız kelime başında (ör. "Işık" engellenmesin) ya da tam kelime olarak aranır
const PREFIX_BAD := ["sik", "amk", "aq", "ibne"]
const WORD_BAD := ["oc", "pic", "got", "cum", "sex", "mal"]
const ANY_BAD := ["orospu", "yarak", "yarrak", "yarram", "pezeven", "kahpe", "kaltak", "siktir", "amina", "amcik",
	"fuck", "shit", "bitch", "nigg", "cunt", "dick", "pussy", "whore", "porn", "nazi", "hitler", "admin", "moderator", "azaleasan"]

## Kullanıcının yazdığını düzeltir: baş/son boşluk, çift boşluk, "İ" → "I".
static func clean(name: String) -> String:
	var s := name.strip_edges().replace("İ", "I")
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s

## Boş dize = uygun; değilse Türkçe hata metni.
static func check(name: String) -> String:
	var s := clean(name)
	if s.length() < 3:
		return "Ad en az 3 karakter olmalı"
	if s.length() > 16:
		return "Ad en çok 16 karakter olabilir"
	for ch in s:
		if not ALLOWED.contains(ch):
			return "Yalnız harf, rakam, boşluk, _ ve - kullanılabilir"
	var n := _norm(s)
	for w in ANY_BAD:
		if n.replace(" ", "").contains(w):
			return "Bu ad uygun değil"
	for tok in n.split(" ", false):
		if tok in WORD_BAD:
			return "Bu ad uygun değil"
		for w in PREFIX_BAD:
			if tok.begins_with(w):
				return "Bu ad uygun değil"
	return ""

## Veritabanı anahtarı (aynı adı iki kişi alamasın diye küçük harf)
static func key(name: String) -> String:
	return clean(name).to_lower()

static func _norm(s: String) -> String:
	var t := s.to_lower()
	var m := {"ı": "i", "ş": "s", "ç": "c", "ğ": "g", "ö": "o", "ü": "u", "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "_": " ", "-": " "}
	for k in m:
		t = t.replace(k, m[k])
	return t
