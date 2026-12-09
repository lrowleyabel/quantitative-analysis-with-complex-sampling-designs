/*


QUANTITATIVE ANALYSIS WITH COMPLEX SAMPLING DESIGNS

Laurence Rowley-Abel, University of Edinburgh

December 2026


Description: This do file runs through some examples of conducting analysis of a dataset with a complex sampling design. We will use the UK Household Longitudinal Study (UKHLS, also called Understanding Society). The overall UKHLS sample is actually made up of many different samples. Generally, the samples within the study are from straitified and clustered sampling designs. The study also uses over-sampling for ethnic minorities and immigrant communities. It also has several weight variables designed to make the sample representative of the UK population. Details on the sampling design of UKHLS can be found in Lynn, 2009, Sample Design for Understanding Society (https://www.understandingsociety.ac.uk/research/publications/publication-514007/).


*/




////	SETUP	////




// Clear the environment
clear all

// Set the path to the folder containing the UKHLS data files
global data_directory "C:\Users\s1895240\OneDrive - University of Edinburgh\PhD\Research Phase\Data\UKHLS\Raw Data\UKDA-6614-stata\stata\stata14_se\ukhls"

// Read in the adult interview data from the latest wave of UKHLS (Wave 15)
use "$data_directory\o_indresp.dta"




////	SET THE SAMPLING DESIGN		////




// First look at some of the key variables that identify individuals, households and aspects of the sampling design
browse pidp /// Each individual's ID number
	   o_hidp //// Each household's ID number
	   o_memorig //// Which sample the individual comes from
	   o_psu //// Which Primary Sampling Unit (i.e., postcode sector) the individual belongs to
	   o_strata //// Which strata the individual belongs to
	   
// In this analysis we'll use the the weight for doing cross-sectional analysis with the main adult interview. Have a look at this variable.
browse o_inding2_xw

// Set the sampling design of the data
svyset o_psu [pweight = o_inding2_xw], strata(o_strata) singleunit(scaled)




////	DESCRIPTIVE STATISTICS		////




// Let's calculate the mean age of individuals in our sample without accounting for the sampling design

// First, look at a summary of the age variable
summarize o_age_dv

// Notice that the minimum is -9... This is not a valid age! This is because negative values are used to indicate missing values.
// We can see this using the labelbook command
labelbook o_age_dv

// Set the missing values to be actual missing values using the mvdecode command
mvdecode o_age_dv, mv(-9 -8 -2 -1)

// Look again at the summary of the age variable
summarize o_age_dv

// The age range is now from 16 to 102, which makes more sense

// Look at the mean age
mean o_age_dv

// The mean age is 51.4, with a standard error of 0.104 and a 95% confidence interval of 51.2 to 51.6

// Now look at the mean age once accounting for the sampling design
svy: mean o_age_dv

// The mean age is now 49.2, with a standard error of 0.182 and a 95% confidence interval of 48.8 to 49.5

// Two things have change: 1) the point estimate is different, and 2) the standard error is larger (and therefore the 95% confidence interval is wider)

// The point estimate changed because of the weights, while the standard error increased because the variance was calculated in a way that accounted for the clustwered and stratified design




// Now let's calculate the proportion in different ethnic groups

// Look at the ethnicity variable
tabulate o_ethn_dv

// Notice that there are some individuals with their ethnicity recorded as 'missing'. Let's set these to actual missing values.
mvdecode o_ethn_dv, mv(-999/-1)

// Now let's recode the ethnicity variable into a variable with fewer groups to make it easier to manage. The groups below represent some of the larger ethnic groups (based on census data) but different groupings could be used depending on the research question of interest and theoretical considerations of ethnic identities and how ethnicity is socially constructed in the UK.
recode o_ethn_dv (1 2 = 1 "White - British/Irish") (4 = 2 "White - Other") (9 = 3 "South Asian - Indian") (10 11 = 4 "South Asian - Pakistani/Bangladeshi") (14 = 5 "Black - Caribbean") (15 = 6 "Black - African") (nonmiss = 7 "Other"), gen(ethnicity)

// Look at the proportion in each ethnic group without accounting for the sampling design
proportion ethnicity

// Now let's recalculate the proportions accounting for the sampling design
svy: proportion ethnicity

// Let's make a table comparing the raw and adjusted proportions (the code below does this using Stata's collection commands, see here for an introduction: https://blog.stata.com/2021/06/07/customizable-tables-in-stata-17-part-2-the-new-collect-command/)
qui: collect clear
qui: collect: proportion ethnicity
qui: collect: svy: proportion ethnicity
qui: collect layout (colname) (cmdset#result[_r_b _r_li _r_ci])
qui: collect label levels cmdset 1 "Raw" 2 "Adjusted", modify
qui: collect style cell, nformat(%9.4f)
collect preview

// What has changed between the raw and adjusted estimates? What features of the sampling design do you think led to this?




// The above calculated the proportion within each ethnic group in the whole of the UK
// Now let's calculate the proportion of people in each ethnic group just within England
// Remember, we cannot simply filter the sample like we normally would using 'keep' or 'if'. Instead we must use the subpop option.

// We first need to define a binary indicator of our subsample of interest

// Look at the labelling of the country variable
labelbook o_country

// Create our subsample indicator
gen subsample = .
replace subsample = 1 if o_country == 1
replace subsample = 0 if inlist(o_count, 2, 3, 4)

// Look at the proportion in each ethnic group in England
svy, subpop(subsample): proportion ethnicity

// Let's look at the proportion in England who identified as Indian, using the raw and unadjusted estimates, and compare it to the 'true' population value from the 2021 Census which was 3.9%

// Raw estimate
proportion ethnicity if subsample == 1

// Adjusted estimate
svy, subpop(subsample): proportion ethnicity

// As you can see, the adjusted results give an estimate that is more in line with the census value (3.9%). The census value also falls within the 95% confidence interval for the adjusted estmiate, but not the raw estimate.




//// 	BIVARIATE ANALYSIS  	////



// Let's imagine we want to analyse how overall physical health  varies across different ethnic groups

// To do this, we will use the questions in UKHLS from the Short Form 12 Health Survey (SF12). This is a set of questions designed to give an overall approximation of an individual's health in different domains (e.g., physical health, mental health) while also keeping the number of questions as minimal as possible to avoid survey fatigue. You can find out more about the SF12 here: Turner-Bowker and Hogue, 2014, Short Form 12 Health Survey (https://link.springer.com/rwe/10.1007/978-94-007-0753-5_2698)

// The relevant variable in UKHLS is o_sf12pcs_dv, which is a cotinuous variable with a potential range from 0 to 100, where higher scores indicate better health.

// Let's first rename the variable to make it easier to work with
rename o_sf12pcs_dv	health

// Recode missing values to actual missing
mvdecode health, mv(-9/-1)

// Summarise the variable
summarize health

// Imagine that we first want to compare the mean value between White and Non-White individuals, before looking at more detailed groups of ethnic minorities
// Lets create a binary indicator of White/Non-White
recode ethnicity (1 2 = 1 "White") (3/7 = 2 "Non-White"), gen(white)

// To compare the mean across these two categories, we could run a t-test (without accounting for the sampling design)
ttest health, by(white)

// What does these unadjusted results suggest?

// Now let's account for the sampling design. Unfortunately, Stata does not allow the ttest command to be run with the svy prefix. Instead, we can run the regress command to test the difference in the mean health score between White and Non-White individuals, and then run the margins command to get the actual mean values.
svy: regress health i.white
margins, at(white = (1 2))

// What does the adjusted result suggest?

// This shows how we can come to different conclusions depending on whether we account for the sampling design or not

// Before we move on, why do you think our analysis is suggesting that Non-White individuals have better health on average, especially given that ethnic inequalities in health are well-estbalished in the UK?

// Look what happens when we also adjust for age
svy: regress health i.white o_age_dv

// We now see that Non-White individuals actually have worse health on average, once accounting for the fact that the Non-White population is younger than the White population




// Now let's turn to a different question. Let's imagine we want to analyse how employment status varies across rural and urban areas

// We'll use the o_jbstat variable (which indicates employment status) and the o_urban_dv variable (which indicates whether the respondent lives in a rural or urban area)

// Look at the employment status variable
tabulate o_jbstat

// Recode the missing values to actual missing
mvdecode o_jbstat, mv(-9/-1)

// Let's also recode the employment status variable to have a more manageable number of categories
labelbook o_jbstat
recode o_jbstat (2 = 1 "Paid employment") (1 = 2 "Self-employed") (3 = 3 "Unemployed") (4 = 4 "Retired") (7 = 5 "Full-time student") (nonmiss = 6 "Other"), gen(employment_status)

// Look at how the employment status variable varies across urban and rural areas (without adjusting for the sampling design)
tabulate employment_status o_urban_dv, col chi

// What do these unadjusted results suggest? What does the chi-square test suggest?

// Now let's recalculate this while adjusting for the sampling design
svy: tabulate employment_status o_urban_dv, col

// Do our results change substantively once adjusting for the sampling design?




////	MULTIVARIATE ANALYSIS	////



// Let's return to our health and ethnicity example. Imagine we want to run a model that looks at differences in health across ethnic group while also accounting for differences in age and education across these groups

// Look at the education variable
tabulate o_hiqual_dv

// Recode the missing values to actual missing
mvdecode o_hiqual_dv, mv(-9/-1)

// Run a regression without accounting for the sampling design
regress health i.ethnicity o_age_dv i.o_hiqual_dv

// Store these unadjusted results
estimates store unadjusted_model

// Now re-run the model, while accounting for the sampling design
svy: regress health i.ethnicity o_age_dv i.o_hiqual_dv

// Store these adjusted results
estimates store adjusted_model

// Compare the adjust an unadjusted results
coefplot unadjusted_model adjusted_model, keep(*.ethnicity) xline(0) base xtitle("Coefficient")

// While the results are broadly the same, how has the clustered nature of the design affected the confidence intervals for the coefficients? Does this change our intepretation of the results for any of the ethnic groups?




// Finally, let's look at running a logistic regression
// Imagine we are analysing the relationship between education and whether you are unemployed

// Let's create a binary indicator of being unemployed
recode employment_status (3 = 1 "Unemployed") (nonmiss = 0 "Not unemployed"), gen(unemployed)

// Run a logistic regression analysing the association between unemployed and education, controlling for age (without adjusting for the sampling design)
logit unemployed i.o_hiqual_dv o_age_dv, or

// Store the unadjusted results
estimates store unadjusted_model

// Now re-run the model adjusting for the sampling design
svy: logit unemployed i.o_hiqual_dv o_age_dv, or

// Store these adjusted results
estimates store adjusted_model

// Compare the adjust an unadjusted results
coefplot unadjusted_model adjusted_model, keep(*.o_hiqual_dv) xline(1) base eform xtitle("Odds ratio")



// Many other types of model or statistic can be estimates using the svy prefix. You can see the list of supported commands by running the below
svy estimation

// However, there are some commands that aren't currently supported with the svy prefix (such as xtreg for longitudinal panel regression models).
// Sometimes people have created alternative commands or found different solutions, so it is worth searching online in these cases.
// Researchers can also consider using alernative models if appropriate (e.g., running a multilevel model using the mixed command instead of a random-effects panel regression with the xtreg command).
// However, if a certain model is required for the analysis and it is not supported by the svy prefix, then the researcher may simply need to report that the complex sampling design could not be taken into account. In such cases, running a sensitivity analysis using a simplified form of the analysis based on commands that are supported by the svy prefix may be the best option. The research can then report this sensitivity analysis in an appendix to the main analysis.