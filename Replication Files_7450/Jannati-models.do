version 18
set more off
  quietly log
  local logon = r(status)
  if "`logon'" == "on" {
	log close
	}

/*************************************************************	*/
/*     	File Name:		jannati-models.do								*/
/*     	Date:   		December 14, 2026								*/
/*      Author: 		Tahia Afra Jannati								*/
/*      Purpose:		Part 2 of 2. Multilevel ordered logit of		*/
/*						willingness to pay higher prices and higher		*/
/*						taxes on constitutional environmental rights,	*/
/*						with first differences.							*/
/*      Input Files:	analysis_data.dta (made by jannati-mk_data.do)	*/
/*      Output Files:	jannati-models.log, tables 1, 2, 4, 5, 6,		*/
/*						figures 1-4, pp_prices.dta, pp_taxes.dta		*/
/*************************************************************	*/


/*********************************************/
/* folder, file names, controls.   */
/*********************************************/

	

global dir "C:\Users\tjannati\OneDrive - University of Iowa\Environment__SP"


/* 8 control variables, so I do not retype them in every model. */

global controls "age male edu incpct ln_gdp pov vdem vuln"

cd "$dir"

log using jannati-models.log, text replace

/* esttab makes the regression tables */

capture which esttab
if _rc ssc install estout, replace


/*********************************************/
/* load the analysis data.                   */
/*********************************************/

/* made by jannati-mk_data.do (or use the file supplied). */

use analysis_data.dta, clear


/****************************/
/* estimation samples (complete cases).      */
/*********************************************/

/* each outcome has two models: */
/* 1 = only the right (all 28 countries) */
/* 2a = the right plus 8 cntrols (main model, about 26 countries). */
/* Taiwan has no World Bank or ND-GAIN data, New zealand was absent in  no poverty. */

generat byte sample1  = !missing(wtp, env_right)

generat byte sample2a = !missing(wtp, env_right, age, male, edu, incpct, ///
	ln_gdp, pov, vdem, vuln)

generat byte sampletax1  = !missing(wtp_tax, env_right)

generat byte sampletax2a = !missing(wtp_tax, env_right, age, male, edu, incpct, ///
	ln_gdp, pov, vdem, vuln)

/* same respondents for both outcomes, only for the descriptive table (Table 2). */

generat byte sample_both = !missing(wtp, wtp_tax, env_right, age, male, edu, ///
	incpct, ln_gdp, pov, vdem, vuln)


	
/* number of countries & respondents in each sample (for the paper). */

foreach s in 1 2a tax1 tax2a {
	egen tag`s' = tag(cid) if sample`s' == 1
	quietly count if tag`s' == 1
	display "Sample `s': " r(N) " countries"
	quietly count if sample`s' == 1
	display "Sample `s': " r(N) " respondents"
}


/*********************************************/
/* descriptve statistics.                   */
/*********************************************/

/* how are the two outcomes distributed? */

tab wtp if sample2a

tab wtp_tax if sampletax2a

/* table 1: one row per country. */

preserve

collapse (mean) price_mean=wtp tax_mean=wtp_tax env_right ln_gdp pov vdem vuln ///
	(count) n_price=wtp n_tax=wtp_tax, by(iso3 ccpname)

order ccpname iso3 env_right n_price n_tax price_mean tax_mean ln_gdp pov vdem vuln

sort ccpname

/* put the numbers in a matrix, with the country code as the row name */
/* esttab save a matrix as an rtf table. */

mkmat env_right n_price n_tax price_mean tax_mean ln_gdp pov vdem vuln, ///
	matrix(T1) rownames(iso3)

matrix colnames T1 = Right N_prices N_taxes Mean_prices Mean_taxes ///
	LogGDP Poverty Democracy Vulnerability

capture noisily esttab matrix(T1, fmt(%9.4g)) using table1_country_overview.rtf, ///
	replace nomtitle nonumber ///
	title("Table 1. Country overview (country codes, ISO3)")

/* ff the rtf table fails, save a csv file so nothing lost */

if _rc != 0 {
	export delimited using table1_country_overview.csv, replace
}

restore

/* table 2: respondents. */

estpost summarize wtp wtp_tax age male edu incpct if sample_both

esttab using table2_individual_descriptives.rtf, replace ///
	cells("count(fmt(0)) mean(fmt(3)) sd(fmt(3)) min(fmt(2)) max(fmt(2))") ///
	nomtitle nonumber label noobs
	
/* there is no Table 3. It was a summary of the country-level variables which Table 1 already shows for every country, so I dropped it and kept the other table numbers */

/* figure 1: country means. Circle = no right, diamond = right. */
/* same country order in both panels (ranked by prices mean). */

preserve

collapse (mean) wtp wtp_tax env_right, by(iso3)

sort wtp

generat rank = _n

local N = _N

forvalues i = 1/`N' {
	local cn = iso3[`i']
	label define country_order `i' "`cn'", add
}

label values rank country_order

twoway scatter rank wtp if env_right == 0, msymbol(O) mcolor(black) ///
 || scatter rank wtp if env_right == 1, msymbol(D) mcolor(gs7) ///
	ylabel(1(1)`N', valuelabel labsize(vsmall) angle(0) nogrid) ///
	yscale(range(0.5 28.5)) xlabel(2(.5)4, nogrid) xscale(range(1.7 4.1)) ///
	ytitle("") xtitle("Country mean (1-5)") title("A. Higher prices") ///
	legend(order(1 "No right" 2 "Explicit right") rows(1) position(6) size(small)) ///
	scheme(s1mono) name(country_prices, replace)

twoway scatter rank wtp_tax if env_right == 0, msymbol(O) mcolor(black) ///
 || scatter rank wtp_tax if env_right == 1, msymbol(D) mcolor(gs7) ///
	ylabel(1(1)`N', valuelabel labsize(vsmall) angle(0) nogrid) ///
	yscale(range(0.5 28.5)) xlabel(2(.5)4, nogrid) xscale(range(1.7 4.1)) ///
	ytitle("") xtitle("Country mean (1-5)") title("B. Higher taxes") ///
	legend(order(1 "No right" 2 "Explicit right") rows(1) position(6) size(small)) ///
	scheme(s1mono) name(country_taxes, replace)

graph combine country_prices country_taxes, cols(2) xsize(12) ysize(8)

graph export figure1_country_means.png, width(3200) replace

restore


/*********************************************/
/* why a multilevel model?                   */
/*********************************************/

/* the constitutional right is a COUNTRY variable and respondents in the same country are not independent. The ICC is the share of the variance that is between countries. If it is clearly above 0, I, need to account for the clustering */

/* I cant use country fixed effects: env_right is the same for all respondents in a country, so country dummies would absorb it, a random intercept lets every country have its own starting level and still lets me estimate the effect of env_right */

mixed wtp || cid:, reml
estat icc

mixed wtp_tax || cid:, reml
estat icc

/* same idea with the ordered logit. */

capture noisily meologit wtp || cid:
capture noisily estat icc

capture noisily meologit wtp_tax || cid:
capture noisily estat icc


/*********************************************/
/* main models: multilevel ordered logit.    */
/*********************************************/

/* the two outcomes are 5-point ordered scales, so I use ordered logit. */
/* meologit = ordered logit with a random intercept for each country. */
/* ordered logit has no base category: the cutpoints do that job. */

/* prices: model 1 (only the right), model 2 (plus controls). */

meologit wtp i.env_right if sample1 || cid:
estadd scalar ncountry = el(e(N_g),1,1)
estimates store ml_p1

meologit wtp i.env_right $controls if sample2a || cid:
estadd scalar ncountry = el(e(N_g),1,1)
estimates store ml_p2

/* Taxes: model 1 (only the right), model 2 (plus controls). */

meologit wtp_tax i.env_right if sampletax1 || cid:
estadd scalar ncountry = el(e(N_g),1,1)
estimates store ml_t1

meologit wtp_tax i.env_right $controls if sampletax2a || cid:
estadd scalar ncountry = el(e(N_g),1,1)
estimates store ml_t2

/* "logit without random effect": a plain ordered logit where the */
/* standard errors are clustered by country. It checks that the */
/* results do not depend on the random intercept. I also use these */
/* two models for the first differences below */

ologit wtp i.env_right $controls if sample2a, vce(cluster cid)
estadd scalar ncountry = e(N_clust)
estimates store ologit_p

ologit wtp_tax i.env_right $controls if sampletax2a, vce(cluster cid)
estadd scalar ncountry = e(N_clust)
estimates store ologit_t


/* table 4: ordered logit results. */

esttab ml_p1 ml_p2 ologit_p ml_t1 ml_t2 ologit_t using table4_ordered_logit.rtf, replace ///
	b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) label ///
	keep(1.env_right $controls) ///
	mtitles("Prices M1" "Prices M2" "Prices clustered" ///
		"Taxes M1" "Taxes M2" "Taxes clustered") ///
	stats(N ncountry, labels("Respondents" "Countries") fmt(0 0))

/***/
/* check: parallel regression assumption.  */
/**************/

/* ordered logit assumes the effect of env_right is the same at every */
/* cutpoint. I compare it to 4 binary logits: answer above 1, above 2, */
/* above 3, above 4. If the coefficients are similar, ordered logit is fine */

forvalues k = 1/4 {
	generat wtp_gt`k' = (wtp > `k') if !missing(wtp)
	generat tax_gt`k' = (wtp_tax > `k') if !missing(wtp_tax)
}

forvalues k = 1/4 {
	logit wtp_gt`k' i.env_right $controls if sample2a, vce(cluster cid)
	estimates store pgt`k'
	logit tax_gt`k' i.env_right $controls if sampletax2a, vce(cluster cid)
	estimates store tgt`k'
}

esttab ologit_p pgt1 pgt2 pgt3 pgt4, b(%9.3f) se(%9.3f) nogaps keep(1.env_right) ///
	mtitles("Ordered" "Above 1" "Above 2" "Above 3" "Above 4")

esttab ologit_t tgt1 tgt2 tgt3 tgt4, b(%9.3f) se(%9.3f) nogaps keep(1.env_right) ///
	mtitles("Ordered" "Above 1" "Above 2" "Above 3" "Above 4")


/**********************************/
/* predicted probabilities and first  */
/* differences (FDs) for the 5 answers.  */
/****************************/

/* the ordered logit coefficients are hard to read, so I use probabilities. */
/* for each answer (1 to 5) I compute the probability when env_right = 0, */
/* when env_right = 1, and the first difference (FD) between them, in */
/* percentage points. The other variables are held at their means. */
/* 5 answers x 2 outcomes = 10 FDs. The 5 FDs of one outcome add up to 0. */
/* i use the plain ordered logit (as in comp06ologit.do) */

/* empty variables to store the results in observations 1 to 5. */
/* p = prices, t = taxes. p0/p1 = probability without/with the right */

foreach s in p t {
	generat p0_`s'   = .
	generat se0_`s'  = .
	generat p1_`s'   = .
	generat se1_`s'  = .
	generat fd_`s'   = .
	generat fdse_`s' = .
	generat fdlo_`s' = .
	generat fdhi_`s' = .
	generat fdpv_`s' = .
}

/* prices. each pass of the loop is one answer (1 to 5). */

forvalues k = 1/5 {

	estimates restore ologit_p

	margins, at((mean) $controls env_right=(0 1)) predict(outcome(`k')) post

	replace p0_p  = _b[1._at]*100 in `k'
	replace se0_p = _se[1._at]*100 in `k'
	replace p1_p  = _b[2._at]*100 in `k'
	replace se1_p = _se[2._at]*100 in `k'

	nlcom _b[2._at] - _b[1._at], iterate(1000) post

	replace fd_p   = _b[_nl_1]*100 in `k'
	replace fdse_p = _se[_nl_1]*100 in `k'
	replace fdlo_p = r(table)[5,1]*100 in `k'
	replace fdhi_p = r(table)[6,1]*100 in `k'
	replace fdpv_p = r(table)[4,1] in `k'
}

/* Taxes. Same steps. */

forvalues k = 1/5 {

	estimates restore ologit_t

	margins, at((mean) $controls env_right=(0 1)) predict(outcome(`k')) post

	replace p0_t  = _b[1._at]*100 in `k'
	replace se0_t = _se[1._at]*100 in `k'
	replace p1_t  = _b[2._at]*100 in `k'
	replace se1_t = _se[2._at]*100 in `k'

	nlcom _b[2._at] - _b[1._at], iterate(1000) post

	replace fd_t   = _b[_nl_1]*100 in `k'
	replace fdse_t = _se[_nl_1]*100 in `k'
	replace fdlo_t = r(table)[5,1]*100 in `k'
	replace fdhi_t = r(table)[6,1]*100 in `k'
	replace fdpv_t = r(table)[4,1] in `k'
}

/* number of respondents in each model. */

estimates restore ologit_p
generat n_p = e(N) in 1/5

estimates restore ologit_t
generat n_t = e(N) in 1/5

/* label the 5 answers */

generat answer = _n in 1/5

label define answer 1 "Very unwilling" 2 "Fairly unwilling" 3 "Neither" ///
	4 "Fairly willing" 5 "Very willing"

label values answer answer

format p0_* se0_* p1_* se1_* fd_* fdse_* fdlo_* fdhi_* %6.2f



/* look at the results. */

list answer p0_p p1_p fd_p fdlo_p fdhi_p fdpv_p n_p in 1/5, noobs

list answer p0_t p1_t fd_t fdlo_t fdhi_t fdpv_t n_t in 1/5, noobs


/* check: the 5 FDs of one outcome should add up to about 0 */

quietly summarize fd_p in 1/5
display "Sum of the 5 FDs, prices: " r(sum)

quietly summarize fd_t in 1/5
display "Sum of the 5 FDs, taxes: " r(sum)

/* table 5: predicted probabilities (percent), first differences */
/* (percentage points), standard errors, 95% CI, respondents */

preserve

keep in 1/5



/* row names for the matrix (no spaces allowed). */

generat str16 anslab = ""
replace anslab = "Very_unwilling"   in 1
replace anslab = "Fairly_unwilling" in 2
replace anslab = "Neither"          in 3
replace anslab = "Fairly_willing"   in 4
replace anslab = "Very_willing"     in 5



/* number of respondents, to write in the table title. */

local np = string(n_p[1], "%9.0fc")
local nt = string(n_t[1], "%9.0fc")



/* 1 matrix for prices, one for taxes */

mkmat p0_p se0_p p1_p se1_p fd_p fdse_p fdlo_p fdhi_p fdpv_p, ///
	matrix(T5p) rownames(anslab)

mkmat p0_t se0_t p1_t se1_t fd_t fdse_t fdlo_t fdhi_t fdpv_t, ///
	matrix(T5t) rownames(anslab)

matrix colnames T5p = P_no_right SE_no_right P_right SE_right FD SE_FD ///
	CI_low CI_high p_value

matrix colnames T5t = P_no_right SE_no_right P_right SE_right FD SE_FD ///
	CI_low CI_high p_value


	/* both panels go into the same rtf file. */

capture noisily esttab matrix(T5p, fmt(%9.4g)) using table5_first_differences.rtf, ///
	replace nomtitle nonumber ///
	title("Table 5. Panel A, higher prices (N = `np'). Probabilities in percent, first differences in percentage points")

capture noisily esttab matrix(T5t, fmt(%9.4g)) using table5_first_differences.rtf, ///
	append nomtitle nonumber ///
	title("Panel B, higher taxes (N = `nt')")

		/* If the rtf table fails, save a csv file so nothing is lost. */

if _rc != 0 {
	export delimited using table5_first_differences.csv, replace
}

restore


/* figure 2: first differences with 95% confidence intervals. */
/* the maroon square is "fairly unwilling" (the reference answer). */

twoway rspike fdlo_p fdhi_p answer, scheme(s1mono) ///
	lcolor(gs0) lwidth(medthick) ///
 || scatter fd_p answer, mcolor(black) msymbol(S) msize(medlarge) ///
 || scatter fd_p answer if answer == 2, mcolor(maroon) msymbol(S) msize(large) ///
	xlabel(1 `" "Very" "unwilling" "' 2 `" "Fairly" "unwilling" "' 3 "Neither" ///
	4 `" "Fairly" "willing" "' 5 `" "Very" "willing" "', labsize(small)) ///
	xtitle("") xscale(range(0.5 5.5)) ///
	ylabel(#5, grid angle(0)) yline(0) ytitle("First difference (percentage points)") ///
	title("A. Higher prices") legend(off) name(fd_prices, replace)

twoway rspike fdlo_t fdhi_t answer, scheme(s1mono) ///
	lcolor(gs0) lwidth(medthick) ///
 || scatter fd_t answer, mcolor(black) msymbol(S) msize(medlarge) ///
 || scatter fd_t answer if answer == 2, mcolor(maroon) msymbol(S) msize(large) ///
	xlabel(1 `" "Very" "unwilling" "' 2 `" "Fairly" "unwilling" "' 3 "Neither" ///
	4 `" "Fairly" "willing" "' 5 `" "Very" "willing" "', labsize(small)) ///
	xtitle("") xscale(range(0.5 5.5)) ///
	ylabel(#5, grid angle(0)) yline(0) ytitle("First difference (percentage points)") ///
	title("B. Higher taxes") legend(off) name(fd_taxes, replace)

graph combine fd_prices fd_taxes, cols(2) ycommon xsize(12) ysize(6)

graph export figure2_first_differences.png, width(3000) replace


/*******************************/
/* figure 3: predicted probabilities.        */
/**************************/

/* stacked bars, as in the bonus part of comp06ologit.do. */
/* each bar is a group (no right / right), split into the */
/* probability of the 5 answers. Other variables at their means */

estimates restore ologit_p

margins, at((mean) $controls env_right=(0 1)) saving(pp_prices, replace)

estimates restore ologit_t

margins, at((mean) $controls env_right=(0 1)) saving(pp_taxes, replace)

preserve

use pp_prices, clear

graph bar _margin, over(_predict) over(_at, relabel(1 "No right" 2 "Right")) ///
	stack asyvars ///
	bar(1, color(maroon)) bar(2, color(maroon*0.5)) bar(3, color(gs12)) ///
	bar(4, color(navy*0.5)) bar(5, color(navy)) ///
	ylabel(0(.2)1, angle(0) nogrid) ytitle("Predicted probability") ///
	title("A. Higher prices") ///
	legend(rows(2) size(small) symxsize(*0.7) keygap(*0.6) colgap(*1.5) ///
	label(1 "Very unwilling") label(2 "Fairly unwilling") label(3 "Neither") ///
	label(4 "Fairly willing") label(5 "Very willing")) ///
	scheme(s1color) name(pp_prices, replace)

use pp_taxes, clear

graph bar _margin, over(_predict) over(_at, relabel(1 "No right" 2 "Right")) ///
	stack asyvars ///
	bar(1, color(maroon)) bar(2, color(maroon*0.5)) bar(3, color(gs12)) ///
	bar(4, color(navy*0.5)) bar(5, color(navy)) ///
	ylabel(0(.2)1, angle(0) nogrid) ytitle("Predicted probability") ///
	title("B. Higher taxes") ///
	legend(rows(2) size(small) symxsize(*0.7) keygap(*0.6) colgap(*1.5) ///
	label(1 "Very unwilling") label(2 "Fairly unwilling") label(3 "Neither") ///
	label(4 "Fairly willing") label(5 "Very willing")) ///
	scheme(s1color) name(pp_taxes, replace)

graph combine pp_prices pp_taxes, cols(2) ycommon xsize(12) ysize(7)

graph export figure3_predicted_probabilities.png, width(3000) replace

restore

/*****************************************/
/* figure 4: coefficient plot.               */
/*********************************************/

/* effect of the constitutional right from the ordered logit */
/* (log-odds), with 95% confidence intervals */
/* left of 0 = less willing to pay, right of 0 = more willing */

estimates restore ml_p2
local b1 = _b[1.env_right]
local s1 = _se[1.env_right]

estimates restore ologit_p
local b2 = _b[1.env_right]
local s2 = _se[1.env_right]

estimates restore ml_t2
local b3 = _b[1.env_right]
local s3 = _se[1.env_right]

estimates restore ologit_t
local b4 = _b[1.env_right]
local s4 = _se[1.env_right]

preserve

clear

set obs 4

generat model = _n

generat coef = .
generat se = .

forvalues i = 1/4 {
	replace coef = `b`i'' if model == `i'
	replace se   = `s`i'' if model == `i'
}

generat lo = coef - 1.96*se
generat hi = coef + 1.96*se

label define model 1 "Prices: multilevel" 2 "Prices: clustered" ///
	3 "Taxes: multilevel" 4 "Taxes: clustered"

label values model model

twoway rcap lo hi model, horizontal scheme(s1mono) lcolor(gs0) lwidth(medthick) ///
 || scatter model coef, mcolor(black) msymbol(D) msize(large) ///
	ylabel(1 2 3 4, valuelabels angle(0)) yscale(reverse range(0.5 4.5)) ///
	xline(0, lpattern(dash)) ///
	xtitle("Ordered logit coefficient (log-odds), 95% CI") ///
	ytitle("") title("Constitutional environmental right") legend(off)

graph export figure4_coefficients.png, width(2600) replace

restore


/*********************************************/
/* check with the multilevel model.          */
/*********************************************/



/* first difference for "fairly unwilling" (answer 2) from the multilevel model, with the random intervept set to zero if stata gives an error hre, ignore it: the first differences above (plain ordered logit) are the ones I report */

estimates restore ml_p2
capture noisily margins, dydx(env_right) predict(pr outcome(2) conditional(fixedonly))

estimates restore ml_t2
capture noisily margins, dydx(env_right) predict(pr outcome(2) conditional(fixedonly))

/*********************************************/
/* robustness: linear multilevel model.      */
/*********************************************/

/* treats the 1-5 scale as a number. the coefficint is in scale points, so it is easy to read. same samples as above */

mixed wtp i.env_right if sample1 || cid:, reml
estadd scalar ncountry = el(e(N_g),1,1)
estimates store lin_p1

mixed wtp i.env_right $controls if sample2a || cid:, reml
estadd scalar ncountry = el(e(N_g),1,1)
estimates store lin_p2

mixed wtp_tax i.env_right if sampletax1 || cid:, reml
estadd scalar ncountry = el(e(N_g),1,1)
estimates store lin_t1

mixed wtp_tax i.env_right $controls if sampletax2a || cid:, reml
estadd scalar ncountry = el(e(N_g),1,1)
estimates store lin_t2

/* table 6: linear models. */

esttab lin_p1 lin_p2 lin_t1 lin_t2 using table6_linear_robustness.rtf, replace ///
	b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) label ///
	keep(1.env_right $controls _cons) ///
	mtitles("Prices M1" "Prices M2" "Taxes M1" "Taxes M2") ///
	stats(N ncountry, labels("Respondents" "Countries") fmt(0 0))


log close
clear
exit