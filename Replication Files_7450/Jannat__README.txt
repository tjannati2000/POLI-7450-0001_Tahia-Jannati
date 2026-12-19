------------------------------------------------------------------------------------------
Tahia Afra Jannati Replication Guide
                ------------------------------------------------------------------------------------------
Jannati, Tahia Afra. 2026. 
Fall 2026
University of Iowa
------------------------------------------------------------------------------------------
Do Files (run in this order):
* Jannati-mk_data.do        [cleans the raw data and merges it into analysis_data.dta]
* Jannati-models.do           [runs the models and makes all tables and figures]


Put all the replication files in one folder, open Jannati-models.do, and change the line that starts with "global dir" to the path of that folder. In my original do file it is C:\Users\tjannati\OneDrive - University of Iowa\Environment__SP.


I included analysis_data.dta, so you do not need to run Jannati-mk_data. But if you want to run, it needs the raw data files listed below, which are not included.


------------------------------------------------------------------------------------------
Raw Data
* ZA7650_v2-0-0.dta         [ISSP 2020 Environment IV, GESIS. Downloaded November or
                             December 2026. https://www.gesis.org/en/issp/modules/
                             issp-modules-by-topic/environment/2020]
* ccpcnc_v5.dta             [Comparative Constitutions Project, Characteristics of
                             National Constitutions v5. Downloaded
                             December 2026. https://comparativeconstitutionsproject.org/
                             download]
* V-Dem-CY-Full+Others-v16.dta
                            [V-Dem Country-Year v16. Downloaded November 2026.
                             https://v-dem.net/data/the-v-dem-dataset/]
* API_NY.GDP.PCAP.PP.KD_DS2_en_csv_v2_256929.csv
                            [World Bank, GDP per capita PPP. Downloaded December 2026.
                             https://data.worldbank.org]
* API_SI.POV.DDAY_DS2_en_csv_v2_257101.csv
                            [World Bank, poverty headcount ratio. Downloaded December
                             2026. https://data.worldbank.org]
* vulnerability.csv         [ND-GAIN Country Index, vulnerability. Downloaded December
                             2026. https://gain.nd.edu/our-work/country-index/]


------------------------------------------------------------------------------------------
Jannati-mk_data.do creates:
* Jannati-mk_data.log      


* crosswalk.dta             
* ccp2020.dta               
* vdem2020.dta              
* gdp_clean.dta             
* poverty_clean.dta         
* ndgain2020.dta            
Analysis Dataset:
* analysis_data.dta         [final merged data: 44,100 ISSP respondents in 28 countries,
                             with the country variables added. Used by Jannati-models.do]
The 6 datasets above are merged into analysis_data.dta. 
------------------------------------------------------------------------------------------
Jannati-models.do creates:
* table1_country_overview.rtf         
* table2_individual_descriptives.rtf  
* table4_ordered_logit.rtf                 
* table5_first_differences.rtf            
* table6_linear_robustness.rtf           
* figure1_country_means.png           
* figure2_first_differences.png      
* figure3_predicted_probabilities.png  
* figure4_coefficients.png              
* pp_prices.dta, pp_taxes.dta          
* jannati-models.log                        
There is no Table 3 (it was dropped).
------------------------------------------------------------------------------------------
Additional Files:
* Jannati-LabBook.txt          [my lab book: data, coding and statistical decisions]
* Jannati-README.txt        [this file]
------------------------------------------------------------------------------------------
NOTES:


1. The programs are written for Stata 18 or above. Jannati-models.do uses the package
   estout (ssc install estout) and installs it if it is missing.
2. Taiwan has no World Bank or ND-GAIN data and New Zealand has no poverty value, so
   the models with controls use 26 countries. The models without controls use all 28.


------------------------------------------------------------------------------------------
VARIABLES: These are the variables used in the analysis:


wtp         Willing to pay higher prices to protect the environment
            (1 very unwilling to 5 very willing)
wtp_tax     Willing to pay higher taxes to protect the environment
            (1 very unwilling to 5 very willing)
env_right   1 if the constitution has an explicit environmental right, 0 if not (CCP, 2020)
age         Age
male        1 if male, 0 if female
edu         Education level (ISCED, 0 to 8)
incpct      Household income rank inside the country (0 to 1)
ln_gdp      Log GDP per capita, PPP (World Bank)
pov         Poverty below 3 USD a day, percent (World Bank)
vdem        Electoral democracy index, 2020 (V-Dem)
vuln        Climate vulnerability, 2020 (ND-GAIN)
cid         Country id (used for the random intercept)


These are variables kept for merging and checks, not used in the models:
iso2 iso3 ccpname gdp_year pov_year m_iso m_ccp m_vdem m_gdp m_pov m_nd
------------------------------------------------------------------------------------------