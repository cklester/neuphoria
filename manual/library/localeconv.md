<!-- Made from include/std/localeconv.e by source/make_library.neu: change the comments there -->
# Names of languages and countries

```euphoria
include std/localeconv.e
```

Its namespace is `localconv`.

The names of locales, for [`std/locale.e`](locale.md): a language and a country, such as `pt_BR`
for Portuguese in Brazil. Some also say in which letters the language is written: `sr_Latn_BA`.
Programs seldom need this file: [`set`] knows the names.

- [Names](#names): [`w32_names`](#w32_names), [`w32_name_canonical`](#w32_name_canonical), [`posix_names`](#posix_names), [`locale_canonical`](#locale_canonical), [`platform_locale`](#platform_locale)
- [From one name to another](#from-one-name-to-another): [`canonical`](#canonical), [`decanonical`](#decanonical), [`canon2win`](#canon2win)

## Names

### w32_names

```euphoria
constant w32_names
```

The names as Windows writes them: `"pt-BR"`. They are in the order of [`posix_names`].

### w32_name_canonical

```euphoria
constant w32_name_canonical
```

The older names of Windows, in the order of [`posix_names`]: `"Portuguese_Brazil"`. Where there is
none, it is the name of [`w32_names`].

### posix_names

```euphoria
constant posix_names
```

The names that are used everywhere else:

| Names |  |  |  |  |  |  |  |
| --- | --- | --- | --- | --- | --- | --- | --- |
| af_ZA | sq_AL | gsw_FR | am_ET | ar_DZ | ar_BH | ar_EG | ar_IQ |
| ar_JO | ar_KW | ar_LB | ar_LY | ar_MA | ar_OM | ar_QA | ar_SA |
| ar_SY | ar_TN | ar_AE | ar_YE | hy_AM | as_IN | az_Cyrl_AZ | az_Latn_AZ |
| ba_RU | eu_ES | be_BY | bn_IN | bs_Cyrl_BA | bs_Latn_BA | br_FR | bg_BG |
| ca_ES | zh_HK | zh_MO | zh_CN | zh_SG | zh_TW | co_FR | hr_BA |
| hr_HR | cs_CZ | da_DK | prs_AF | dv_MV | nl_BE | nl_NL | en_AU |
| en_BZ | en_CA | en_029 | en_IN | en_IE | en_JM | en_MY | en_NZ |
| en_PH | en_SG | en_ZA | en_TT | en_GB | en_US | en_ZW | et_EE |
| fo_FO | fil_PH | fi_FI | fr_BE | fr_CA | fr_FR | fr_LU | fr_MC |
| fr_CH | fy_NL | gl_ES | ka_GE | de_AT | de_DE | de_LI | de_LU |
| de_CH | el_GR | kl_GL | gu_IN | ha_Latn_NG | he_IL | hi_IN | hu_HU |
| is_IS | ig_NG | id_ID | iu_Latn_CA | iu_Cans_CA | ga_IE | it_IT | it_CH |
| ja_JP | kn_IN | kk_KZ | kh_KH | qut_GT | rw_RW | kok_IN | ko_KR |
| ky_KG | lo_LA | lv_LV | lt_LT | dsb_DE | lb_LU | mk_MK | ms_BN |
| ms_MY | ml_IN | mt_MT | mi_NZ | arn_CL | mr_IN | moh_CA | mn_Cyrl_MN |
| mn_Mong_CN | ne_IN | ne_NP | nb_NO | nn_NO | oc_FR | or_IN | ps_AF |
| fa_IR | pl_PL | pt_BR | pt_PT | pa_IN | quz_BO | quz_EC | quz_PE |
| ro_RO | rm_CH | ru_RU | smn_FI | smj_NO | smj_SE | se_FI | se_NO |
| se_SE | sms_FI | sma_NO | sma_SE | sa_IN | sr_Cyrl_BA | sr_Latn_BA | sr_Cyrl_CS |
| sr_Latn_CS | ns_ZA | tn_ZA | si_LK | sk_SK | sl_SI | es_AR | es_BO |
| es_CL | es_CO | es_CR | es_DO | es_EC | es_SV | es_GT | es_HN |
| es_MX | es_NI | es_PA | es_PY | es_PE | es_PR | es_ES | es_ES_tradnl |
| es_US | es_UY | es_VE | sw_KE | sv_FI | sv_SE | syr_SY | tg_Cyrl_TJ |
| tmz_Latn_DZ | ta_IN | tt_RU | te_IN | th_TH | bo_BT | bo_CN | tr_TR |
| tk_TM | ug_CN | uk_UA | wen_DE | tr_IN | ur_PK | uz_Cyrl_UZ | uz_Latn_UZ |
| vi_VN | cy_GB | wo_SN | xh_ZA | sah_RU | ii_CN | yo_NG | zu_ZA |

### locale_canonical

```euphoria
constant locale_canonical
```

The same as [`posix_names`]

### platform_locale

```euphoria
constant platform_locale
```

[`w32_name_canonical`] on Windows, and [`posix_names`] on Linux and macOS

## From one name to another

### canonical

```euphoria
function canonical(sequence new_locale)
```

Gives the usual name of a locale: `"pt_BR"`.

**Parameters:**

- `new_locale`: the name in any of the three forms

**Returns:** The name from [`posix_names`], or `new_locale` if it is not in the lists. On Windows, what comes
after a dot is left out.

**Example:**

```euphoria
? canonical("pt-BR")                 -- "pt_BR"
? canonical("Portuguese_Brazil")     -- "pt_BR"
```

**See also:** [`decanonical`], [`canon2win`]

### decanonical

```euphoria
function decanonical(sequence new_locale)
```

Gives the name of a locale from [`platform_locale`]: `"Portuguese_Brazil"` on Windows, and `"pt_BR"`
on Linux and macOS.

**Parameters:**

- `new_locale`: the name in any of the three forms

**Returns:** The name, or `new_locale` if it is not in the lists.

**See also:** [`canonical`]

### canon2win

```euphoria
function canon2win(sequence new_locale)
```

Gives the name of a locale as Windows writes it.

**Parameters:**

- `new_locale`: a name from [`posix_names`]

**Returns:** The name from [`w32_names`], or `"C"` if `new_locale` is not in the list.

**Example:**

```euphoria
? canon2win("pt_BR")      -- "pt-BR"
```

**See also:** [`canonical`]

[`canon2win`]: #canon2win
[`canonical`]: #canonical
[`decanonical`]: #decanonical
[`platform_locale`]: #platform_locale
[`posix_names`]: #posix_names
[`set`]: locale.md#set
[`w32_name_canonical`]: #w32_name_canonical
[`w32_names`]: #w32_names
