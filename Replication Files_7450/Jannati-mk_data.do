version 18
set more off
  quietly log
  local logon = r(status)
  if "`logon'" == "on" {
	log close
	}

/*************************************************	*/
/*     	File Name:		jannati-mk_data.do								*/
/*     	Date:   		December 14, 2026								*/
/*      Author: 		Tahia Afra Jannati								*/
/*      Purpose:		Part 1 of 2. Cleans the raw data and merges the	*/
/*						ISSP respondents with the country data. Saves	*/
/*						analysis_data.dta, used by jannati-models.do.	*/
/*      Input Files:	ZA7650_v2-0-0.dta, ccpcnc_v5.dta,				*/
/*						V-Dem-CY-Full+Others-v16.dta, World Bank GDP	*/
/*						and poverty csv files, vulnerability.csv		*/
/*      Output Files:	jannati-mk_data.log, analysis_data.dta,			*/
/*						crosswalk.dta, ccp2020.dta, vdem2020.dta,		*/
/*						gdp_clean.dta, poverty_clean.dta,				*/
/*						ndgain2020.dta									*/
/*********************************************	*/


/*********************************************/
/* Settings: folder, file names, controls.   */
/*********************************************/



global dir "C:\Users\tjannati\OneDrive - University of Iowa\Environment__SP"

global issp_file "ZA7650_v2-0-0.dta"
global ccp_file  "ccpcnc_v5.dta"
global vdem_file "V-Dem-CY-Full+Others-v16.dta"
global gdp_file  "API_NY.GDP.PCAP.PP.KD_DS2_en_csv_v2_256929.csv"
global pov_file  "API_SI.POV.DDAY_DS2_en_csv_v2_257101.csv"
global nd_file   "vulnerability.csv"

cd "$dir"

log using jannati-mk_data.log, text replace

/***************************/
/* country crosswalk. ISSP has 2-letter      */
/* codes, V-Dem & World Bank have ISO3,    */
/* CCP has country names.                    */
/*****************************/

clear

input str2 iso2 str3 iso3 str30 ccpname
"AT" "AUT" "Austria"
"AU" "AUS" "Australia"
"CH" "CHE" "Switzerland"
"CN" "CHN" "China"
"DE" "DEU" "Germany"
"DK" "DNK" "Denmark"
"ES" "ESP" "Spain"
"FI" "FIN" "Finland"
"FR" "FRA" "France"
"HR" "HRV" "Croatia"
"HU" "HUN" "Hungary"
"IN" "IND" "India"
"IS" "ISL" "Iceland"
"IT" "ITA" "Italy"
"JP" "JPN" "Japan"
"KR" "KOR" "South Korea"
"LT" "LTU" "Lithuania"
"NO" "NOR" "Norway"
"NZ" "NZL" "New Zealand"
"PH" "PHL" "Philippines"
"RU" "RUS" "Russia"
"SE" "SWE" "Sweden"
"SI" "SVN" "Slovenia"
"SK" "SVK" "Slovak Republic"
"TH" "THA" "Thailand"
"TW" "TWN" "Taiwan"
"US" "USA" "United States"
"ZA" "ZAF" "South Africa"
end

isid iso2

save crosswalk.dta, replace

/*********************************************/
/* main independent varible: constitutional */
/* environmental right (CCP).                */
/*********************************************/

/* i use the constitution in force in 2020, the ISSP survey year. */
/* env_right = 1 if the constitution has an explicit right, 0 if not. */

use "$ccp_file", clear

keep if year == 2020 & c_inforce == 1

generat byte env_right = (envref_3 == 1) if !missing(envref_3)

rename country ccpname

keep ccpname env_right

isid ccpname

save ccp2020.dta, replace


/*********************************************/
/*control: democracy (V-Dem, 2020).         */
/*********************************************/

use country_text_id year v2x_polyarchy using "$vdem_file", clear

keep if year == 2020

rename country_text_id iso3
rename v2x_polyarchy vdem

keep iso3 vdem

isid iso3

save vdem2020.dta, replace


/*********************************************/
/* control: GDP per capita (World Bank).     */
/*********************************************/

/* csv has 4 rows of notes, the header in row 5, data from row 6. */
	/* Column 5 is the year 1960, so the year y is in column y - 1960 + 5. */

import delimited using "$gdp_file", varnames(nonames) rowrange(6:) clear

rename v2 iso3

forvalues y = 2010/2020 {
	local col = `y' - 1960 + 5
	rename v`col' y`y'
}

destring y2010-y2020, replace force

keep iso3 y2010-y2020

/* I use the most recent value between 2010 and 2020. */

generat gdp = .
generat gdp_year = .

forvalues y = 2010/2020 {
	replace gdp = y`y' if !missing(y`y')
	replace gdp_year = `y' if !missing(y`y')
}

		/* I use the log of GDP because GDP is very skewed. */

generat ln_gdp = ln(gdp)

keep iso3 ln_gdp gdp_year

isid iso3

save gdp_clean.dta, replace


/*********************************************/
	/* Control: absolute pverty (World Bank).   */
/*********************************************/

import delimited using "$pov_file", varnames(nonames) rowrange(6:) clear

rename v2 iso3

forvalues y = 2010/2020 {
	local col = `y' - 1960 + 5
	rename v`col' y`y'
}

destring y2010-y2020, replace force

keep iso3 y2010-y2020

	/* same rule as gdp: the most recent value between 2010 & 2020. */

generat pov = .
generat pov_year = .

forvalues y = 2010/2020 {
	replace pov = y`y' if !missing(y`y')
	replace pov_year = `y' if !missing(y`y')
}

keep iso3 pov pov_year

isid iso3

save poverty_clean.dta, replace


/*********************************************/
/* control: climate vulnerability (ND-GAIN). */
/*********************************************/

/* column 1 is the ISO3 code, colum 3 is 1995, so column 28 is 2020. */

import delimited using "$nd_file", varnames(nonames) rowrange(2:) clear

rename v1 iso3
rename v28 vuln

keep iso3 vuln

destring vuln, replace force

isid iso3

save ndgain2020.dta, replace


/*********************************************/
/* Individual data: ISSP Environment IV.     */
/*********************************************/

use "$issp_file", clear

rename c_alphan iso2

keep iso2 v26 v27 AGE SEX EDULEVEL *_INC

/* dependent variables. ISSP codes 1 = very willing ... 5 = very unwilling. */
/* i reversed them so a HIGHER number means MORE willing to pay. */

generat byte wtp     = 6 - v26 if inrange(v26,1,5)
generat byte wtp_tax = 6 - v27 if inrange(v27,1,5)

/* check the recoding: 1 becomes 5, 2 become 4, & so on. */

tab v26 wtp
tab v27 wtp_tax

/* individual controls. */

generat age = AGE if inrange(AGE,15,110)

generat byte male = (SEX == 1) if inlist(SEX,1,2)

generat edu = EDULEVEL if inrange(EDULEVEL,0,8)

/* income: every country has its own income variable (like AT_INC). */
/* i put them in one variable, then turn income into a rank inside */
/* each country (0 to 1), so income is comparable across countries. */

generat hhinc = .

levelsof iso2, local(countries)

foreach c of local countries {
	capture confirm variable `c'_INC
	if !_rc {
		replace hhinc = `c'_INC if iso2 == "`c'" & `c'_INC >= 0
	}
}

bysort iso2: egen inc_rank = rank(hhinc)
bysort iso2: egen inc_n = count(hhinc)

generat incpct = inc_rank/inc_n if inc_n > 0

tabstat wtp wtp_tax incpct, by(iso2) stat(n mean) nototal

drop inc_rank inc_n hhinc *_INC AGE SEX EDULEVEL v26 v27


/*********************************************/
/* merge the country data onto respondents.  */
/* m:1 = many respondents, one country row.  */
/*********************************************/

merge m:1 iso2 using crosswalk.dta, keep(master match) gen(m_iso)
assert m_iso == 3

merge m:1 ccpname using ccp2020.dta, keep(master match) gen(m_ccp)
assert m_ccp == 3
assert !missing(env_right)

merge m:1 iso3 using vdem2020.dta, keep(master match) gen(m_vdem)

merge m:1 iso3 using gdp_clean.dta, keep(master match) gen(m_gdp)

merge m:1 iso3 using poverty_clean.dta, keep(master match) gen(m_pov)

merge m:1 iso3 using ndgain2020.dta, keep(master match) gen(m_nd)

/* numeric country id, needed for the random intercept. */

encode iso3, gen(cid)

label var wtp       "Willingness to pay higher prices (1-5)"
label var wtp_tax   "Willingness to pay higher taxes (1-5)"
label var env_right "Constitutional environmental right"
label var age       "Age"
label var male      "Male"
label var edu       "Education (ISCED)"
label var incpct    "Relative household income rank"
label var ln_gdp    "Log GDP per capita, PPP"
label var pov       "Poverty below USD 3/day (percent)"
label var vdem      "Electoral democracy index"
label var vuln      "Climate vulnerability (ND-GAIN)"

compress

save analysis_data.dta, replace

describe

summarize wtp wtp_tax age male edu incpct ln_gdp pov vdem vuln

misstable summarize wtp wtp_tax age male edu incpct env_right ln_gdp pov vdem vuln

/* Countries with & without the right. */

preserve

collapse (mean) env_right, by(iso3)

tab env_right

list iso3 env_right, noobs

restore


log close
clear
exit