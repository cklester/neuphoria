namespace localconv

--****
-- # Names of languages and countries
--
-- The names of locales, for [`std/locale.e`](locale.md): a language and a country, such as `pt_BR`
-- for Portuguese in Brazil. Some also say in which letters the language is written: `sr_Latn_BA`.
-- Programs seldom need this file: [`set`] knows the names.
--****
-- ## Names

--**
-- The names as Windows writes them: `"pt-BR"`. They are in the order of [`posix_names`].
public constant w32_names = {
	"af-ZA",
	"sq-AL",
	"gsw-FR",
	"am-ET",
	"ar-DZ",
	"ar-BH",
	"ar-EG",
	"ar-IQ",
	"ar-JO",
	"ar-KW",
	"ar-LB",
	"ar-LY",
	"ar-MA",
	"ar-OM",
	"ar-QA",
	"ar-SA",
	"ar-SY",
	"ar-TN",
	"ar-AE",
	"ar-YE",
	"hy-AM",
	"as-IN",
	"az-Cyrl-AZ",
	"az-Latn-AZ",
	"ba-RU",
	"eu-ES",
	"be-BY",
	"bn-IN",
	"bs-Cyrl-BA",
	"bs-Latn-BA",
	"br-FR",
	"bg-BG",
	"ca-ES",
	"zh-HK",
	"zh-MO",
	"zh-CN",
	"zh-SG",
	"zh-TW",
	"co-FR",
	"hr-BA",
	"hr-HR",
	"cs-CZ",
	"da-DK",
	"prs-AF",
	"dv-MV",
	"nl-BE",
	"nl-NL",
	"en-AU",
	"en-BZ",
	"en-CA",
	"en-029",
	"en-IN",
	"en-IE",
	"en-JM",
	"en-MY",
	"en-NZ",
	"en-PH",
	"en-SG",
	"en-ZA",
	"en-TT",
	"en-GB",
	"en-US",
	"en-ZW",
	"et-EE",
	"fo-FO",
	"fil-PH",
	"fi-FI",
	"fr-BE",
	"fr-CA",
	"fr-FR",
	"fr-LU",
	"fr-MC",
	"fr-CH",
	"fy-NL",
	"gl-ES",
	"ka-GE",
	"de-AT",
	"de-DE",
	"de-LI",
	"de-LU",
	"de-CH",
	"el-GR",
	"kl-GL",
	"gu-IN",
	"ha-Latn-NG",
	"he-IL",
	"hi-IN",
	"hu-HU",
	"is-IS",
	"ig-NG",
	"id-ID",
	"iu-Latn-CA",
	"iu-Cans-CA",
	"ga-IE",
	"it-IT",
	"it-CH",
	"ja-JP",
	"kn-IN",
	"kk-KZ",
	"kh-KH",
	"qut-GT",
	"rw-RW",
	"kok-IN",
	"ko-KR",
	"ky-KG",
	"lo-LA",
	"lv-LV",
	"lt-LT",
	"dsb-DE",
	"lb-LU",
	"mk-MK",
	"ms-BN",
	"ms-MY",
	"ml-IN",
	"mt-MT",
	"mi-NZ",
	"arn-CL",
	"mr-IN",
	"moh-CA",
	"mn-Cyrl-MN",
	"mn-Mong-CN",
	"ne-IN",
	"ne-NP",
	"nb-NO",
	"nn-NO",
	"oc-FR",
	"or-IN",
	"ps-AF",
	"fa-IR",
	"pl-PL",
	"pt-BR",
	"pt-PT",
	"pa-IN",
	"quz-BO",
	"quz-EC",
	"quz-PE",
	"ro-RO",
	"rm-CH",
	"ru-RU",
	"smn-FI",
	"smj-NO",
	"smj-SE",
	"se-FI",
	"se-NO",
	"se-SE",
	"sms-FI",
	"sma-NO",
	"sma-SE",
	"sa-IN",
	"sr-Cyrl-BA",
	"sr-Latn-BA",
	"sr-Cyrl-CS",
	"sr-Latn-CS",
	"ns-ZA",
	"tn-ZA",
	"si-LK",
	"sk-SK",
	"sl-SI",
	"es-AR",
	"es-BO",
	"es-CL",
	"es-CO",
	"es-CR",
	"es-DO",
	"es-EC",
	"es-SV",
	"es-GT",
	"es-HN",
	"es-MX",
	"es-NI",
	"es-PA",
	"es-PY",
	"es-PE",
	"es-PR",
	"es-ES",
	"es-ES_tradnl",
	"es-US",
	"es-UY",
	"es-VE",
	"sw-KE",
	"sv-FI",
	"sv-SE",
	"syr-SY",
	"tg-Cyrl-TJ",
	"tmz-Latn-DZ",
	"ta-IN",
	"tt-RU",
	"te-IN",
	"th-TH",
	"bo-BT",
	"bo-CN",
	"tr-TR",
	"tk-TM",
	"ug-CN",
	"uk-UA",
	"wen-DE",
	"tr-IN",
	"ur-PK",
	"uz-Cyrl-UZ",
	"uz-Latn-UZ",
	"vi-VN",
	"cy-GB",
	"wo-SN",
	"xh-ZA",
	"sah-RU",
	"ii-CN",
	"yo-NG",
	"zu-ZA"
	}
	
--**
-- The older names of Windows, in the order of [`posix_names`]: `"Portuguese_Brazil"`. Where there is
-- none, it is the name of [`w32_names`].
public constant w32_name_canonical = {
	"Afrikaans_South Africa",
	"Albanian_Albania",
	"Alsatian_France",
	"Amharic_Ethiopia",
	"Arabic_Algeria",
	"Arabic_Bahrain",
	"Arabic_Egypt",
	"Arabic_Iraq",
	"Arabic_Jordan",
	"Arabic_Kuwait",
	"Arabic_Lebanon",
	"Arabic_Libya",
	"Arabic_Morocco",
	"Arabic_Oman",
	"Arabic_Qatar",
	"Arabic_Saudi Arabia",
	"Arabic_Syria",
	"Arabic_Tunisia",
	"Arabic_United Arab Emirates",
	"Arabic_Yemen",
	"Armenian_Armenia",
	"Assamese_India",
	"Azerbaijani (Cyrillic)_Azerbaijan",
	"Azerbaijani (Latin)_Azerbaijan",
	"Bashkir_Russia",
	"Basque_Spain",
	"Belarusian_Belarus",
	"Bengali_India",
	"Bosnian (Cyrillic)_Bosnia and Herzegovina",
	"Bosnian (Latin)_Bosnia & Herzegovina",
	"Breton_France",
	"Bulgarian_Bulgaria",
	"Catalan_Spain",
	"Chinese (Traditional)_Hong Kong SAR",
	"Chinese (Traditional)_Macao SAR",
	"Chinese (Simplified)_China",
	"Chinese (Simplified)_Singapore",
	"Chinese (Traditional)_Taiwan",
	"Corsican_France",
	"Croatian_Bosnia & Herzegovina",
	"Croatian_Croatia",
	"Czech_Czechia",
	"Danish_Denmark",
	"Persian_Afghanistan",
	"Divehi_Maldives",
	"Dutch_Belgium",
	"Dutch_Netherlands",
	"English_Australia",
	"English_Belize",
	"English_Canada",
	"English_Caribbean",
	"English_India",
	"English_Ireland",
	"English_Jamaica",
	"English_Malaysia",
	"English_New Zealand",
	"English_Philippines",
	"English_Singapore",
	"English_South Africa",
	"English_Trinidad & Tobago",
	"English_United Kingdom",
	"English_United States",
	"English_Zimbabwe",
	"Estonian_Estonia",
	"Faroese_Faroe Islands",
	"Filipino_Philippines",
	"Finnish_Finland",
	"French_Belgium",
	"French_Canada",
	"French_France",
	"French_Luxembourg",
	"French_Monaco",
	"French_Switzerland",
	"Western Frisian_Netherlands",
	"Galician_Spain",
	"Georgian_Georgia",
	"German_Austria",
	"German_Germany",
	"German_Liechtenstein",
	"German_Luxembourg",
	"German_Switzerland",
	"Greek_Greece",
	"Kalaallisut_Greenland",
	"Gujarati_India",
	"Hausa (Latin)_Nigeria",
	"Hebrew_Israel",
	"Hindi_India",
	"Hungarian_Hungary",
	"Icelandic_Iceland",
	"Igbo_Nigeria",
	"Indonesian_Indonesia",
	"Inuktitut (Latin)_Canada",
	"Inuktitut (Syllabics)_Canada",
	"Irish_Ireland",
	"Italian_Italy",
	"Italian_Switzerland",
	"Japanese_Japan",
	"Kannada_India",
	"Kazakh_Kazakhstan",
	"kh-KH",
	"qut-GT",
	"Kinyarwanda_Rwanda",
	"Konkani_India",
	"Korean_Korea",
	"Kyrgyz_Kyrgyzstan",
	"Lao_Laos",
	"Latvian_Latvia",
	"Lithuanian_Lithuania",
	"Lower Sorbian_Germany",
	"Luxembourgish_Luxembourg",
	"Macedonian_North Macedonia",
	"Malay_Brunei",
	"Malay_Malaysia",
	"Malayalam_India",
	"Maltese_Malta",
	"mi-NZ",
	"Mapuche_Chile",
	"Marathi_India",
	"Mohawk_Canada",
	"Mongolian_Mongolia",
	"Mongolian (Traditional Mongolian)_China",
	"Nepali_India",
	"Nepali_Nepal",
	"nb-NO",
	"Norwegian Nynorsk_Norway",
	"Occitan_France",
	"Odia_India",
	"Pashto_Afghanistan",
	"Persian_Iran",
	"Polish_Poland",
	"Portuguese_Brazil",
	"Portuguese_Portugal",
	"Punjabi_India",
	"Quechua_Bolivia",
	"Quechua_Ecuador",
	"Quechua_Peru",
	"Romanian_Romania",
	"Romansh_Switzerland",
	"Russian_Russia",
	"Sami (Inari)_Finland",
	"Sami (Lule)_Norway",
	"Sami (Lule)_Sweden",
	"Sami (Northern)_Finland",
	"Northern Sami_Norway",
	"Sami (Northern)_Sweden",
	"Sami (Skolt)_Finland",
	"Sami (Southern)_Norway",
	"Sami (Southern)_Sweden",
	"Sanskrit_India",
	"Serbian (Cyrillic)_Bosnia and Herzegovina",
	"Serbian (Latin)_Bosnia & Herzegovina",
	"sr-Cyrl-CS",
	"sr-Latn-CS",
	"ns-ZA",
	"Setswana_South Africa",
	"Sinhala_Sri Lanka",
	"Slovak_Slovakia",
	"Slovenian_Slovenia",
	"Spanish_Argentina",
	"Spanish_Bolivia",
	"Spanish_Chile",
	"Spanish_Colombia",
	"Spanish_Costa Rica",
	"Spanish_Dominican Republic",
	"Spanish_Ecuador",
	"Spanish_El Salvador",
	"Spanish_Guatemala",
	"Spanish_Honduras",
	"Spanish_Mexico",
	"Spanish_Nicaragua",
	"Spanish_Panama",
	"Spanish_Paraguay",
	"Spanish_Peru",
	"Spanish_Puerto Rico",
	"Spanish_Spain",
	"Spanish_Spain",
	"Spanish_United States",
	"Spanish_Uruguay",
	"Spanish_Venezuela",
	"Kiswahili_Kenya",
	"Swedish_Finland",
	"Swedish_Sweden",
	"Syriac_Syria",
	"Tajik (Cyrillic)_Tajikistan",
	"tmz-Latn-DZ",
	"Tamil_India",
	"Tatar_Russia",
	"Telugu_India",
	"Thai_Thailand",
	"bo-BT",
	"Tibetan_China",
	"tr-TR",
	"Turkmen_Turkmenistan",
	"Uyghur_China",
	"Ukrainian_Ukraine",
	"wen-DE",
	"tr-IN",
	"Urdu_Pakistan",
	"Uzbek (Cyrillic)_Uzbekistan",
	"Uzbek (Latin)_Uzbekistan",
	"Vietnamese_Vietnam",
	"Welsh_United Kingdom",
	"Wolof_Senegal",
	"isiXhosa_South Africa",
	"Sakha_Russia",
	"Yi_China",
	"Yoruba_Nigeria",
	"isiZulu_South Africa"
}

--**
-- The names that are used everywhere else:
--
-- | Names |  |  |  |  |  |  |  |
-- | --- | --- | --- | --- | --- | --- | --- | --- |
-- | af_ZA | sq_AL | gsw_FR | am_ET | ar_DZ | ar_BH | ar_EG | ar_IQ |
-- | ar_JO | ar_KW | ar_LB | ar_LY | ar_MA | ar_OM | ar_QA | ar_SA |
-- | ar_SY | ar_TN | ar_AE | ar_YE | hy_AM | as_IN | az_Cyrl_AZ | az_Latn_AZ |
-- | ba_RU | eu_ES | be_BY | bn_IN | bs_Cyrl_BA | bs_Latn_BA | br_FR | bg_BG |
-- | ca_ES | zh_HK | zh_MO | zh_CN | zh_SG | zh_TW | co_FR | hr_BA |
-- | hr_HR | cs_CZ | da_DK | prs_AF | dv_MV | nl_BE | nl_NL | en_AU |
-- | en_BZ | en_CA | en_029 | en_IN | en_IE | en_JM | en_MY | en_NZ |
-- | en_PH | en_SG | en_ZA | en_TT | en_GB | en_US | en_ZW | et_EE |
-- | fo_FO | fil_PH | fi_FI | fr_BE | fr_CA | fr_FR | fr_LU | fr_MC |
-- | fr_CH | fy_NL | gl_ES | ka_GE | de_AT | de_DE | de_LI | de_LU |
-- | de_CH | el_GR | kl_GL | gu_IN | ha_Latn_NG | he_IL | hi_IN | hu_HU |
-- | is_IS | ig_NG | id_ID | iu_Latn_CA | iu_Cans_CA | ga_IE | it_IT | it_CH |
-- | ja_JP | kn_IN | kk_KZ | kh_KH | qut_GT | rw_RW | kok_IN | ko_KR |
-- | ky_KG | lo_LA | lv_LV | lt_LT | dsb_DE | lb_LU | mk_MK | ms_BN |
-- | ms_MY | ml_IN | mt_MT | mi_NZ | arn_CL | mr_IN | moh_CA | mn_Cyrl_MN |
-- | mn_Mong_CN | ne_IN | ne_NP | nb_NO | nn_NO | oc_FR | or_IN | ps_AF |
-- | fa_IR | pl_PL | pt_BR | pt_PT | pa_IN | quz_BO | quz_EC | quz_PE |
-- | ro_RO | rm_CH | ru_RU | smn_FI | smj_NO | smj_SE | se_FI | se_NO |
-- | se_SE | sms_FI | sma_NO | sma_SE | sa_IN | sr_Cyrl_BA | sr_Latn_BA | sr_Cyrl_CS |
-- | sr_Latn_CS | ns_ZA | tn_ZA | si_LK | sk_SK | sl_SI | es_AR | es_BO |
-- | es_CL | es_CO | es_CR | es_DO | es_EC | es_SV | es_GT | es_HN |
-- | es_MX | es_NI | es_PA | es_PY | es_PE | es_PR | es_ES | es_ES_tradnl |
-- | es_US | es_UY | es_VE | sw_KE | sv_FI | sv_SE | syr_SY | tg_Cyrl_TJ |
-- | tmz_Latn_DZ | ta_IN | tt_RU | te_IN | th_TH | bo_BT | bo_CN | tr_TR |
-- | tk_TM | ug_CN | uk_UA | wen_DE | tr_IN | ur_PK | uz_Cyrl_UZ | uz_Latn_UZ |
-- | vi_VN | cy_GB | wo_SN | xh_ZA | sah_RU | ii_CN | yo_NG | zu_ZA |
public constant posix_names = {
	"af_ZA",
	"sq_AL",
	"gsw_FR",
	"am_ET",
	"ar_DZ",
	"ar_BH",
	"ar_EG",
	"ar_IQ",
	"ar_JO",
	"ar_KW",
	"ar_LB",
	"ar_LY",
	"ar_MA",
	"ar_OM",
	"ar_QA",
	"ar_SA",
	"ar_SY",
	"ar_TN",
	"ar_AE",
	"ar_YE",
	"hy_AM",
	"as_IN",
	"az_Cyrl_AZ",
	"az_Latn_AZ",
	"ba_RU",
	"eu_ES",
	"be_BY",
	"bn_IN",
	"bs_Cyrl_BA",
	"bs_Latn_BA",
	"br_FR",
	"bg_BG",
	"ca_ES",
	"zh_HK",
	"zh_MO",
	"zh_CN",
	"zh_SG",
	"zh_TW",
	"co_FR",
	"hr_BA",
	"hr_HR",
	"cs_CZ",
	"da_DK",
	"prs_AF",
	"dv_MV",
	"nl_BE",
	"nl_NL",
	"en_AU",
	"en_BZ",
	"en_CA",
	"en_029",
	"en_IN",
	"en_IE",
	"en_JM",
	"en_MY",
	"en_NZ",
	"en_PH",
	"en_SG",
	"en_ZA",
	"en_TT",
	"en_GB",
	"en_US",
	"en_ZW",
	"et_EE",
	"fo_FO",
	"fil_PH",
	"fi_FI",
	"fr_BE",
	"fr_CA",
	"fr_FR",
	"fr_LU",
	"fr_MC",
	"fr_CH",
	"fy_NL",
	"gl_ES",
	"ka_GE",
	"de_AT",
	"de_DE",
	"de_LI",
	"de_LU",
	"de_CH",
	"el_GR",
	"kl_GL",
	"gu_IN",
	"ha_Latn_NG",
	"he_IL",
	"hi_IN",
	"hu_HU",
	"is_IS",
	"ig_NG",
	"id_ID",
	"iu_Latn_CA",
	"iu_Cans_CA",
	"ga_IE",
	"it_IT",
	"it_CH",
	"ja_JP",
	"kn_IN",
	"kk_KZ",
	"kh_KH",
	"qut_GT",
	"rw_RW",
	"kok_IN",
	"ko_KR",
	"ky_KG",
	"lo_LA",
	"lv_LV",
	"lt_LT",
	"dsb_DE",
	"lb_LU",
	"mk_MK",
	"ms_BN",
	"ms_MY",
	"ml_IN",
	"mt_MT",
	"mi_NZ",
	"arn_CL",
	"mr_IN",
	"moh_CA",
	"mn_Cyrl_MN",
	"mn_Mong_CN",
	"ne_IN",
	"ne_NP",
	"nb_NO",
	"nn_NO",
	"oc_FR",
	"or_IN",
	"ps_AF",
	"fa_IR",
	"pl_PL",
	"pt_BR",
	"pt_PT",
	"pa_IN",
	"quz_BO",
	"quz_EC",
	"quz_PE",
	"ro_RO",
	"rm_CH",
	"ru_RU",
	"smn_FI",
	"smj_NO",
	"smj_SE",
	"se_FI",
	"se_NO",
	"se_SE",
	"sms_FI",
	"sma_NO",
	"sma_SE",
	"sa_IN",
	"sr_Cyrl_BA",
	"sr_Latn_BA",
	"sr_Cyrl_CS",
	"sr_Latn_CS",
	"ns_ZA",
	"tn_ZA",
	"si_LK",
	"sk_SK",
	"sl_SI",
	"es_AR",
	"es_BO",
	"es_CL",
	"es_CO",
	"es_CR",
	"es_DO",
	"es_EC",
	"es_SV",
	"es_GT",
	"es_HN",
	"es_MX",
	"es_NI",
	"es_PA",
	"es_PY",
	"es_PE",
	"es_PR",
	"es_ES",
	"es_ES_tradnl",
	"es_US",
	"es_UY",
	"es_VE",
	"sw_KE",
	"sv_FI",
	"sv_SE",
	"syr_SY",
	"tg_Cyrl_TJ",
	"tmz_Latn_DZ",
	"ta_IN",
	"tt_RU",
	"te_IN",
	"th_TH",
	"bo_BT",
	"bo_CN",
	"tr_TR",
	"tk_TM",
	"ug_CN",
	"uk_UA",
	"wen_DE",
	"tr_IN",
	"ur_PK",
	"uz_Cyrl_UZ",
	"uz_Latn_UZ",
	"vi_VN",
	"cy_GB",
	"wo_SN",
	"xh_ZA",
	"sah_RU",
	"ii_CN",
	"yo_NG",
	"zu_ZA"
}

--**
-- The same as [`posix_names`]
public constant locale_canonical = posix_names

--****
-- Elsewhere: constant platform_locale
-- [`w32_name_canonical`] on Windows, and [`posix_names`] on Linux and macOS

ifdef UNIX then
	public constant platform_locale = posix_names
elsedef
	public constant platform_locale = w32_name_canonical
end ifdef

--****
-- ## From one name to another

--**
-- Gives the usual name of a locale: `"pt_BR"`.
--
-- Parameters:
-- - `new_locale`: the name in any of the three forms
--
-- Returns:
-- The name from [`posix_names`], or `new_locale` if it is not in the lists. On Windows, what comes
-- after a dot is left out.
--
-- Example 1:
-- ```
-- ? canonical("pt-BR")                 -- "pt_BR"
-- ? canonical("Portuguese_Brazil")     -- "pt_BR"
-- ```
--
-- See Also:
-- [`decanonical`], [`canon2win`]

public function canonical(sequence new_locale)
	integer w, ws, p, n
	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef
	p = find(new_locale, posix_names)
	w = find(new_locale, w32_names)
	ws = find(new_locale, w32_name_canonical)
	if p != 0 then
		n = p
	elsif w != 0 then
		n = w
	elsif ws != 0 then
		n = ws
	else
		--unknown, can not be canonical
		return new_locale
	end if
	new_locale = locale_canonical[n]
	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef
	return new_locale
end function

--**
-- Gives the name of a locale from [`platform_locale`]: `"Portuguese_Brazil"` on Windows, and `"pt_BR"`
-- on Linux and macOS.
--
-- Parameters:
-- - `new_locale`: the name in any of the three forms
--
-- Returns:
-- The name, or `new_locale` if it is not in the lists.
--
-- See Also:
-- [`canonical`]

public function decanonical(sequence new_locale)
	integer w, ws, p, n
	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef
	p = find(new_locale, posix_names)
	w = find(new_locale, w32_names)
	ws = find(new_locale, w32_name_canonical)
	if p != 0 then
		n = p
	elsif w != 0 then
		n = w
	elsif ws != 0 then
		n = ws
	else
		--unknown, can not be canonical
		return new_locale
	end if
	new_locale = platform_locale[n]
	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef
	return new_locale
end function

--**
-- Gives the name of a locale as Windows writes it.
--
-- Parameters:
-- - `new_locale`: a name from [`posix_names`]
--
-- Returns:
-- The name from [`w32_names`], or `"C"` if `new_locale` is not in the list.
--
-- Example 1:
-- ```
-- ? canon2win("pt_BR")      -- "pt-BR"
-- ```
--
-- See Also:
-- [`canonical`]

public function canon2win(sequence new_locale)
	integer w, n

	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef

	w = find(new_locale, posix_names)
	if w = 0 then
		-- unknown
		return "C"
	end if

	new_locale = w32_names[w]

	ifdef WINDOWS then
		n = find('.', new_locale) 
		if n then
			new_locale = remove(new_locale, n, length(new_locale))
		end if
	end ifdef

	return new_locale
end function
