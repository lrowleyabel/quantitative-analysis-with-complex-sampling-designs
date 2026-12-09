
################################################################################
#
# QUANTITATIVE ANALYSIS WITH COMPLEX SAMPLING DESIGNS
#
# Laurence Rowley-Abel, University of Edinburgh
#
# December 2026
#
# Description:
# This script demonstrates analysis of a dataset with a complex sampling
# design, using the UK Household Longitudinal Study (UKHLS), also called
# Understanding Society.
#
# The UKHLS sample includes several different samples, generally using
# stratified and clustered sampling designs. It also uses over-sampling for
# ethnic minorities and immigrant communities, and provides weights designed
# to make the sample representative of the UK population.
#
# Details of the sampling design can be found in:
# Lynn (2009), Sample Design for Understanding Society.
# https:#www.understandingsociety.ac.uk/research/publications/publication-514007/
#
################################################################################


################################################################################
#
# SETUP
#
################################################################################


# Install packages if necessary
# install.packages(c("haven", "dplyr", "stringr" ,"survey", "ggplot2", "gt",
#                    "broom", "tidyr", "purrr"))

# Load packages
library(haven)
library(dplyr)
library(stringr)
library(survey)
library(ggplot2)
library(gt)
library(broom)
library(tidyr)
library(purrr)

# Clear the environment

# Set the path to the folder containing the UKHLS data files
data_directory <- "C:/Users/s1895240/OneDrive - University of Edinburgh/PhD/Research Phase/Data/UKHLS/Raw Data/UKDA-6614-stata/stata/stata14_se/ukhls"

# Read in adult interview data from the latest wave of UKHLS (Wave 15)
ukhls <- read_dta(file.path(data_directory, "o_indresp.dta"), col_select = c(
  "pidp",
  "o_hidp",
  "o_memorig",
  "o_psu",
  "o_strata",
  "o_inding2_xw",
  "o_age_dv",
  "o_ethn_dv",
  "o_country",
  "o_sf12pcs_dv",
  "o_jbstat",
  "o_urban_dv",
  "o_hiqual_dv"
))


################################################################################
#
# SET THE SAMPLING DESIGN
#
################################################################################


# First look at some of the key variables that identify individuals,
# households and aspects of the sampling design

ukhls %>%
  select(pidp, o_hidp, o_memorig, o_psu, o_strata)

# pidp: Individual ID number
# o_hidp: Household ID number
# o_memorig: Which sample the individual comes from
# o_psu: Primary Sampling Unit (postcode sector)
# o_strata: Sampling stratum


# In this analysis we'll use the the weight for doing cross-sectional analysis
# with the main adult interview. Have a look at this variable.

ukhls%>%
  select(o_inding2_xw)


# Set the sampling design of the data
ukhls_design <- svydesign(
  ids = ~o_psu,
  strata = ~o_strata,
  weights = ~o_inding2_xw,
  data = ukhls
)

# Set how lonely PSUs are handled
options(survey.lonely.psu = "average")



################################################################################
#
# DESCRIPTIVE STATISTICS
#
################################################################################


# ------------------------------------------------------------------------------
# MEAN AGE
# ------------------------------------------------------------------------------


# Look at a summary of the age variable
summary(ukhls$o_age_dv)

# Notice that the minimum is -9. This is not a valid age! Negative values are
# used to indicate missing values.

# Set the missing values to NA
# Note that we have to do this separately for the raw data and the design object

# For the raw data, we can just use the mutate function from the dplyr package
ukhls <- ukhls %>%
  mutate(o_age_dv = ifelse(o_age_dv < 0, NA, o_age_dv))

# For the design object, we use the update function
ukhls_design <- ukhls_design%>%
  update(o_age_dv = ifelse(o_age_dv < 0, NA, o_age_dv))


# Look at the mean age without accounting for the sampling design
mean_age<- mean(ukhls$o_age_dv, na.rm = TRUE)

mean_age

# Calculate the standard error (the standard deviation devided by the square root of the sample size)
se_age<- sd(ukhls$o_age_dv, na.rm = TRUE) /
  sqrt(sum(!is.na(ukhls$o_age_dv)))

se_age

# Calculate the 95% confidence interval
lower_ci<- mean_age - (1.96*se_age)
upper_ci<- mean_age + (1.96*se_age)

# Print the mean, SE and 95% confidence interval
cat(paste("Mean:", round(mean_age, 2), "\nSE:", round(se_age, 2), "\n95% conf. int.:", round(lower_ci, 2), "-", round(upper_ci, 2)))

# The mean age is 51.4, with a standard error of 0.104 and a 95% confidence interval of 51.2 to 51.6


# Now calculate the mean age accounting for the sampling design
svy_mean_age<- svymean(~o_age_dv, ukhls_design, na.rm = TRUE)

svy_mean_age

# Look at the 95% confidence interval
confint(svy_mean_age)


# The mean age is now 49.2, with a standard error of 0.182 and a 95% confidence interval of 48.8 to 49.5

# Two things have change: 1) the point estimate is different, and 2) the standard error is larger (and therefore the 95% confidence interval is wider)

# The point estimate changed because of the weights, while the standard error increased because the variance was calculated in a way that accounted for the clustwered and stratified design


# ------------------------------------------------------------------------------
# PROPORTIONS IN DIFFERENT ETHNIC GROUPS
# ------------------------------------------------------------------------------


# Look at the ethnicity variable
table(ukhls$o_ethn_dv)

# Set missing values to actual missing values
ukhls <- ukhls %>%
  mutate(o_ethn_dv = ifelse(o_ethn_dv %in% -9:-1, NA, o_ethn_dv))

ukhls_design <- ukhls_design %>%
  update(o_ethn_dv = ifelse(o_ethn_dv %in% -9:-1, NA, o_ethn_dv))


# Now let's recode the ethnicity variable into a variable with fewer groups to
# make it easier to manage. The groups below represent some of the larger ethnic
# groups (based on census data) but different groupings could be used depending
# on the research question of interest and theoretical considerations of ethnic
# identities and how ethnicity is socially constructed in the UK.

# To recode categorical variables read into R from a .dta file, we need to know
# which numeric codes represent which categories.
# We could have read the data in using other packages that allow you to read in 
# the categorical variables as string variables, however this can make analysis
# difficult as some of the variable labels in UKHLS are not consistently recorded
# (e.g., having extra white space etc.). This is likely because the files were designed
# to be used in Stata, where the underlying numeric values define the categories
# and the labels are just to show the user what the numeric values mean.

# To find the mapping between the numeric values and the actual categories, we can
# either search for the variable on the UKHLS online variable search: https://www.understandingsociety.ac.uk/documentation/mainstage/variables/
# or look in the documentation that came with the data download (the relevant file is
# o_indresp_ukda_data_dictionary.rtf, under UKDA-6614-stata > mrdoc > ukda_data_dictionaries.zip > ukhls)

# Using that mapping, let's recode the ethnicity variable
ukhls <- ukhls %>%
  mutate(
    ethnicity = case_when(
      o_ethn_dv %in% c(1, 2) ~ "White - British/Irish",
      o_ethn_dv == 4 ~ "White - Other",
      o_ethn_dv == 9 ~ "South Asian - Indian",
      o_ethn_dv %in% c(10, 11) ~ "South Asian - Pakistani/Bangladeshi",
      o_ethn_dv == 14 ~ "Black - Caribbean",
      o_ethn_dv == 15 ~ "Black - African",
      !is.na(o_ethn_dv) ~ "Other",
      TRUE ~ NA_character_
    )%>%
      factor(levels = c("White - British/Irish",
                        "White - Other",
                        "South Asian - Indian",
                        "South Asian - Pakistani/Bangladeshi",
                        "Black - Caribbean",
                        "Black - African",
                        "Other"))
  )


ukhls_design <- ukhls_design %>%
  update(
    ethnicity = case_when(
      o_ethn_dv %in% c(1, 2) ~ "White - British/Irish",
      o_ethn_dv == 4 ~ "White - Other",
      o_ethn_dv == 9 ~ "South Asian - Indian",
      o_ethn_dv %in% c(10, 11) ~ "South Asian - Pakistani/Bangladeshi",
      o_ethn_dv == 14 ~ "Black - Caribbean",
      o_ethn_dv == 15 ~ "Black - African",
      !is.na(o_ethn_dv) ~ "Other",
      TRUE ~ NA_character_
    )%>%
      factor(levels = c("White - British/Irish",
                        "White - Other",
                        "South Asian - Indian",
                        "South Asian - Pakistani/Bangladeshi",
                        "Black - Caribbean",
                        "Black - African",
                        "Other"))
  )




# Look at the proportion in each ethnic group without accounting for
# the sampling design (along with a 95% confidence interval for each proportion)

ukhls %>%
  group_by(ethnicity) %>%
  summarise(
    n = n(),
    proportion = n() / nrow(ukhls),
    lower_ci = binom.test(n, nrow(ukhls))$conf.int[1],
    upper_ci = binom.test(n, nrow(ukhls))$conf.int[2]
  )


# Calculate the proportions accounting for the sampling design
svymean(~ethnicity, ukhls_design, na.rm = TRUE)

# Calculate confidence intervals for those proportions
confint(svymean(~ethnicity, ukhls_design, na.rm = TRUE))


# Make a table comparing raw and adjusted proportions

# Dataframe with the raw proportions
raw_props <- ukhls %>%
  filter(!is.na(ethnicity))%>%
  group_by(ethnicity) %>%
  summarise(
    n = n(),
    raw_proportion = n() / nrow(ukhls),
    raw_lower_ci = binom.test(n, nrow(ukhls))$conf.int[1],
    raw_upper_ci = binom.test(n, nrow(ukhls))$conf.int[2]
  )

# Dataframe with the ajusted proportions
adjusted_props <- data.frame(ethnicity = levels(ukhls$ethnicity),
                             adjusted_proportion = coef(svymean(~ethnicity, ukhls_design, na.rm = TRUE)),
                             adjusted_lower_ci = confint(svymean(~ethnicity, ukhls_design, na.rm = TRUE))[,1],
                             adjusted_upper_ci = confint(svymean(~ethnicity, ukhls_design, na.rm = TRUE))[,2])
  
  
  
# Join the dataframes
comparison<- left_join(raw_props, adjusted_props, by = "ethnicity")

# Display it as a clean table
gt(comparison)%>%
  fmt_auto()

# What has changed between the raw and adjusted estimates?
# What features of the sampling design do you think led to this?


# ------------------------------------------------------------------------------
# SUBPOPULATION ANALYSIS: ENGLAND
# ------------------------------------------------------------------------------


# The above calculated the proportion within each ethnic group in the whole of the UK
# Now let's calculate the proportion of people in each ethnic group just within England
# Remember, we cannot simply filter the sample like we normally would using the filer function.
# Instead we must use the subset function on our design object.


# Calculate the weighted proportions in England
svymean(~ethnicity, subset(ukhls_design, o_country == 1), na.rm = TRUE)



# Let's look at the proportion in England who identified as Indian, using the
# raw and unadjusted estimates and compare it to the 'true' population value
# from the 2021 Census which was 3.9%

# Raw estimate
ukhls %>%
  filter(!is.na(ethnicity) & o_country == 1)%>%
  group_by(ethnicity) %>%
  summarise(
    n = n(),
    raw_proportion = n() / nrow(ukhls),
    raw_lower_ci = binom.test(n, nrow(ukhls))$conf.int[1],
    raw_upper_ci = binom.test(n, nrow(ukhls))$conf.int[2]
  )

# Adjusted estimate
svymean(~ethnicity, subset(ukhls_design, o_country == 1), na.rm = TRUE)
confint(svymean(~ethnicity, subset(ukhls_design, o_country == 1), na.rm = TRUE))

# As you can see, the adjusted results give an estimate that is more in line
# with the census value (3.9%). The census value also falls within the
# 95% confidence interval for the adjusted estmiate, but not the raw estimate.



################################################################################
#
# BIVARIATE ANALYSIS
#
################################################################################


# ------------------------------------------------------------------------------
# PHYSICAL HEALTH AND ETHNICITY
# ------------------------------------------------------------------------------


# Let's imagine we want to analyse how overall physical health  varies across
# different ethnic groups

# To do this, we will use the questions in UKHLS from the Short Form 12 Health
# Survey (SF12). This is a set of questions designed to give an overall
# approximation of an individual's health in different domains (e.g., physical
# health, mental health) while also keeping the number of questions as minimal
# as possible to avoid survey fatigue. You can find out more about the SF12
# here: Turner-Bowker and Hogue, 2014, Short Form 12 Health Survey
# (https:#link.springer.com/rwe/10.1007/978-94-007-0753-5_2698)

# The relevant variable in UKHLS is o_sf12pcs_dv, which is a continuous variable
# with a potential range from 0 to 100, where higher scores indicate better health.


# Let's rename the variable to make it easier to deal with
ukhls <- ukhls %>%
  rename(health = o_sf12pcs_dv)

ukhls_design<- ukhls_design%>%
  update(health = o_sf12pcs_dv)

# Replace missing values with NA
ukhls<- ukhls%>%
  mutate(health = ifelse(health < 0, NA, health))

ukhls_design<- ukhls_design%>%
  update(health = ifelse(health < 0, NA, health))

# Summarise the variable in the raw data to understand its distribution
summary(ukhls$health)

# Imagine that we first want to compare the mean value between White and Non-White
# individuals, before looking at more detailed groups of ethnic minorities

# Lets create a binary indicator of White/Non-White
ukhls <- ukhls %>%
  mutate(
    white = case_when(ethnicity %in% c("White - British/Irish", "White - Other") ~ "White",
            !is.na(ethnicity) ~ "Non-White",
            TRUE ~ NA_character_
    )%>%
      factor(levels = c("White", "Non-White"))
    )

ukhls_design <- ukhls_design %>%
  update(
    white = case_when(ethnicity %in% c("White - British/Irish", "White - Other") ~ "White",
                      !is.na(ethnicity) ~ "Non-White",
                      TRUE ~ NA_character_
    )%>%
      factor(levels = c("White", "Non-White"))
  )


# Compare the mean health score between White and Non-White individuals using a t-test
# without accounting for the sampling design

t.test(health ~ white, data = ukhls)


# Now run a t-test accounting for the sampling design
svyttest(health ~ white, ukhls_design)


# The svyttest function doesn't actually give us the mean in each group
# so let's also calculate the mean health score in each group

# We can do this using the svyby function, which allows you to run a survey function
# across multiple groups

# It takes the arguments:
# formula = the formula to pass to the function calculating the estimate
# by = a formula defining the groups over which to calculate the estimate
# FUN = the survey function that will calculate the estimate
# design = the design object

svyby(
  formula = ~health,
  by = ~white,
  FUN = svymean,
  design = ukhls_design,
  na.rm = TRUE
)



# What does the adjusted result suggest?
  
# This shows how we can come to different conclusions depending on whether we account for the sampling design or not

# Before we move on, why do you think our analysis is suggesting that Non-White individuals have better health on average, especially given that ethnic inequalities in health are well-estbalished in the UK?
  
# Look what happens when we also adjust for age
svyglm(health ~ white + o_age_dv, design = ukhls_design)%>%
  summary()

# We now see that Non-White individuals actually have worse health on average, once accounting for the fact that the Non-White population is younger than the White population


# ------------------------------------------------------------------------------
# EMPLOYMENT STATUS IN RURAL / URBAN AREAS
# ------------------------------------------------------------------------------



# Now let's turn to a different question. Let's imagine we want to analyse how employment status varies across rural and urban areas

# We'll use the o_jbstat variable (which indicates employment status) and the o_urban_dv variable (which indicates whether the respondent lives in a rural or urban area)

# Look at the employment status variable
table(ukhls$o_jbstat)


# Recode missing values
ukhls <- ukhls %>%
  mutate(
    o_jbstat = ifelse(o_jbstat %in% -9:-1,
                      NA, o_jbstat)
  )

ukhls_design <- ukhls_design %>%
  update(
    o_jbstat = ifelse(o_jbstat %in% -9:-1,
                      NA, o_jbstat)
  )



# Recode employment status into fewer categories
ukhls <- ukhls %>%
  mutate(
    employment_status = case_when(
      o_jbstat == 2 ~ "Paid employment",
      o_jbstat == 1 ~ "Self-employed",
      o_jbstat == 3 ~ "Unemployed",
      o_jbstat == 4 ~ "Retired",
      o_jbstat == 7 ~ "Full-time student",
      !is.na(o_jbstat) ~ "Other",
      TRUE ~ NA_character_
    )%>%
      factor(levels = c("Paid employment",
                        "Self-employed",
                        "Unemployed",
                        "Retired",
                        "Full-time student",
                        "Other"))
  )

ukhls_design <- ukhls_design %>%
  update(
    employment_status = case_when(
      o_jbstat == 2 ~ "Paid employment",
      o_jbstat == 1 ~ "Self-employed",
      o_jbstat == 3 ~ "Unemployed",
      o_jbstat == 4 ~ "Retired",
      o_jbstat == 7 ~ "Full-time student",
      !is.na(o_jbstat) ~ "Other",
      TRUE ~ NA_character_
    )%>%
      factor(levels = c("Paid employment",
                        "Self-employed",
                        "Unemployed",
                        "Retired",
                        "Full-time student",
                        "Other"))
  )


# Let's give the o_urban_dv variable labels
ukhls<- ukhls%>%
  mutate(o_urban_dv = case_when(o_urban_dv == 1 ~ "Urban",
                                o_urban_dv == 2 ~ "Rural",
                                T ~ NA))

ukhls_design<- ukhls_design%>%
  update(o_urban_dv = case_when(o_urban_dv == 1 ~ "Urban",
                                o_urban_dv == 2 ~ "Rural",
                                T ~ NA))

# Look at how employment status varies across urban and rural areas without accounting for sampling design
table(ukhls$employment_status, ukhls$o_urban_dv)%>%
  prop.table(margin = 2)

# Run a chi-square test to see if the differences are significant
table(ukhls$employment_status, ukhls$o_urban_dv)%>%
chisq.test()


# Now account for the sampling design
svytable(~employment_status + o_urban_dv, ukhls_design)%>%
  prop.table(margin = 2)


# Run a chi-square test
svychisq(~employment_status + o_urban_dv, ukhls_design)


# Do our results change substantively once we account for the sampling design?


################################################################################
#
# MULTIVARIATE ANALYSIS
#
################################################################################


# ------------------------------------------------------------------------------
# LINEAR REGRESSION: PHYSICAL HEALTH AND ETHNICITY
# ------------------------------------------------------------------------------


# Let's return to our health and ethnicity example.
# Imagine we want to run a model that looks at differences in health across
# ethnic group while also accounting for differences in age and education
# across these groups


# Look at the education variable
table(ukhls$o_hiqual_dv)


# Recode missing values to NA
ukhls <- ukhls %>%
  mutate(o_hiqual_dv = ifelse(o_hiqual_dv < 0, NA, o_hiqual_dv))

ukhls_design <- ukhls_design %>%
  update(o_hiqual_dv = ifelse(o_hiqual_dv < 0, NA, o_hiqual_dv))

# Let's give the education variable labels
ukhls<- ukhls%>%
  mutate(o_hiqual_dv = case_when(o_hiqual_dv == 1 ~ "Degree",
                                 o_hiqual_dv == 2 ~ "Other higher degree",
                                 o_hiqual_dv == 3 ~ "A-Level etc",
                                 o_hiqual_dv == 4 ~ "GCSE etc",
                                 o_hiqual_dv == 5 ~ "Other qualification",
                                 o_hiqual_dv == 9 ~ "No qualifications",
                                 T ~ NA)%>%
                                  factor(levels = c("Degree",
                                                    "Other higher degree",
                                                    "A-Level etc",
                                                    "GCSE etc",
                                                    "Other qualification",
                                                    "No qualifications")))

ukhls_design<- ukhls_design%>%
  update(o_hiqual_dv = case_when(o_hiqual_dv == 1 ~ "Degree",
                                 o_hiqual_dv == 2 ~ "Other higher degree",
                                 o_hiqual_dv == 3 ~ "A-Level etc",
                                 o_hiqual_dv == 4 ~ "GCSE etc",
                                 o_hiqual_dv == 5 ~ "Other qualification",
                                 o_hiqual_dv == 9 ~ "No qualification",
                                 T ~ NA)%>%
                                   factor(levels = c("Degree",
                                                     "Other higher degree",
                                                     "A-Level etc",
                                                     "GCSE etc",
                                                     "Other qualification",
                                                     "No qualifications")))


# Run a linear regression modelling the association between health and ethnicity
# controlling for age and education, without accounting for the sampling design
unadjusted_model <- lm(health ~ ethnicity + o_age_dv + o_hiqual_dv, data = ukhls)

summary(unadjusted_model)


# Run the model accounting for the sampling design
adjusted_model <- svyglm( health ~ ethnicity + o_age_dv + o_hiqual_dv, design = ukhls_design)

summary(adjusted_model)


# Compare the adjusted and unadjusted results

# Extract unadjusted results
unadjusted_results <- tidy(
  unadjusted_model,
  conf.int = TRUE
)

# Extract adjusted results
adjusted_results <- tidy(
  adjusted_model,
  conf.int = TRUE
)

# Combine results
model_comparison <- bind_rows(
  unadjusted_results %>% mutate(Model = "Unadjusted"),
  adjusted_results %>% mutate(Model = "Adjusted")
)


# Plot the ethnicity coefficients from the unadjusted and adjusted models
model_comparison %>%
  filter(str_detect(term, "ethnicity"))%>%
  mutate(term = str_remove(term, "ethnicity"))%>%
ggplot(aes(x = estimate, y = term, colour = Model)) +
  geom_point(position = position_dodge(width = 0.4)) +
  geom_errorbar(aes(xmin = conf.low, xmax = conf.high), width = 0.2, position = position_dodge(width = 0.4)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  labs(x = "Regression coefficient", y = "Ethnic group", colour = "Model") +
  theme_minimal()


# While the results are broadly the same, how has the clustered nature of
# the design affected the confidence intervals for the coefficients?
# Does this change our interpretation of the results for any ethnic groups?


# ------------------------------------------------------------------------------
# LOGISTIC REGRESSION: EDUCATION AND UNEMPLOYMENT
# ------------------------------------------------------------------------------


# Finally, let's look at running a logistic regression
# Imagine we are analysing the relationship between education and whether you are unemployed


# Create a binary indicator of being unemployed
ukhls <- ukhls %>%
  mutate(unemployed = case_when(employment_status == "Unemployed" ~ 1,
                                !is.na(employment_status) ~ 0,
                                TRUE ~ NA_real_))

ukhls_design <- ukhls_design %>%
  update(unemployed = case_when(employment_status == "Unemployed" ~ 1,
                                !is.na(employment_status) ~ 0,
                                TRUE ~ NA_real_))


# Run a logistic regression without accounting for the sampling design
unadjusted_model <- glm(unemployed ~ o_hiqual_dv + o_age_dv, data = ukhls, family = binomial())

summary(unadjusted_model)

# Calculate odds ratios
exp(coef(unadjusted_model))


# Run a logistic regression accounting for the sampling design
adjusted_model <- svyglm(unemployed ~ o_hiqual_dv + o_age_dv, design = ukhls_design, family = quasibinomial())

summary(adjusted_model)

# Calculate odds ratios
exp(coef(adjusted_model))


# Compare the adjusted and unadjusted results

# Extract unadjusted results
unadjusted_results <- tidy(
  unadjusted_model,
  conf.int = TRUE
)

# Extract adjusted results
adjusted_results <- tidy(
  adjusted_model,
  conf.int = TRUE
)

# Combine results and convert coefficients and confidence intervals
# into odds ratios
model_comparison <- bind_rows(
  unadjusted_results %>% mutate(Model = "Unadjusted"),
  adjusted_results %>% mutate(Model = "Adjusted")
) %>%
  mutate(
    OR = exp(estimate),
    OR_low = exp(conf.low),
    OR_high = exp(conf.high)
  )


# Plot the odds ratios for education for the unadjusted and adjusted model
model_comparison %>%
  filter(str_detect(term, "o_hiqual_dv"))%>%
  mutate(term = str_remove(term, "o_hiqual_dv"))%>%
ggplot(aes(x = OR, y = term, colour = Model)) +
  geom_point(position = position_dodge(width = 0.4)) +
  geom_errorbar(aes(xmin = OR_low, xmax = OR_high), width = 0.2, position = position_dodge(width = 0.4)) +
  geom_vline(xintercept = 1, linetype = "dashed") +
  labs(x = "Odds ratio", y = "Education", colour = "Model") +
  theme_minimal()


################################################################################
#
# OTHER SURVEY ANALYSIS FUNCITIONS
#
################################################################################


# The survey package provides many other functions for analysing complex
# survey data, which can be found here: https://cran.r-project.org/web/packages/survey/survey.pdf


# However, there are some models that aren't currently supported by the survey package
# (such as longitudinal panel regression models).
# Sometimes people have created alternative functions or found different solutions,
# so it is worth searching online in these cases.
# Researchers can also consider using alternative models if appropriate (e.g.,
# running a multilevel model instead of a random-effects panel regression).
# However, if a certain model is required for the analysis and it is not supported by the survey package,
# then the researcher may simply need to report that the complex sampling design
# could not be taken into account.
# In such cases, running a sensitivity analysis using a simplified form of the
# analysis based on commands that are supported by the svy prefix may be the best
# option. The research can then report this sensitivity analysis in an appendix
# to the main analysis.

################################################################################
