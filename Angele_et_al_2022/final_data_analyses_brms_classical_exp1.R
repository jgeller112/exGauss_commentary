# final_data_analyses_brms_classical_exp1.R
# Applies the classical ex-Gaussian parameterization (via {cogmod}) to Exp 1 RT data.
# This script is prepared according to the methodology described in ms.qmd.
# Reference: Angele et al. (2022) Experiment 1

library(tidyverse)
library(brms)
library(cogmod)
library(qs2)

# -------------------------------------------------------------------------
# 1. Setup Classical Ex-Gaussian Family ({cogmod})
# -------------------------------------------------------------------------
# Uses cogmod's cogmod_exgaussian() family and cogmod_exgaussian_stanvars()
# (cogmod >= 0.3.6). In this classical parameterization:
#   - mu is the location parameter of the Gaussian component (identity link,
#     the cogmod default)
#   - tau is the mean of the exponential component (log link; cogmod's default
#     is softplus, overridden via link_tau = "log" as in ms.qmd)
#   - sigma is the SD of the Gaussian component (log link; cogmod's default is
#     softplus, overridden via link_sigma = "log" as in ms.qmd)

# -------------------------------------------------------------------------
# 2. Load and Filter Exp 1 Data
# -------------------------------------------------------------------------
# Note: Run this script with the working directory set to the folder containing this script.
# (i.e. /workspaces/exGauss_commentary)
exp1_all_participants <- read_csv("Angele_et_al_2022/participant_data_exp1.csv")

exp1 <- fs::dir_ls(path = "Angele_et_al_2022/data_exp1", glob = "*.csv") %>%
  map_dfr(read_csv, .id = "source", col_type = cols(
    .default = col_character(), 
    rt = col_double(), 
    corr = col_integer(), 
    TrialID = col_integer()
  )) %>% 
  filter(!is.na(TrialID) & TrialID < 1000) %>%
  select(source, participant, date, OS, frameRate, rt, corr, TrialID, StimulusType, Condition, PrimeDuration, Prime, Target)

exp1$device <- ifelse(exp1$OS %in% c("Linux armv7l", "Linux armv8l"), "android", "computer")

# Only consider valid participants (filtering out duplicates, ages of 99, etc.)
exp1_actual_participants <- filter(
  exp1_all_participants, 
  (PROLIFIC_PID %in% exp1$participant) & 
  (grepl("^sub-[0-9]{3}$", PROLIFIC_PID)) & 
  !(PROLIFIC_PID %in% c("sub-097")) & 
  (`What is your age?` != 99) & 
  (`Response ID` != "R_sU4qJ6UCe9jRKs9")
)

# Filtering participants based on accuracy (>= 80% correct) and full completion (480 trials)
exp1_accuracy_by_participant <- exp1 %>% 
  filter(participant %in% exp1_actual_participants$PROLIFIC_PID) %>% 
  group_by(source) %>% 
  summarise(acc = mean(corr == 1), N = n())

exp1_participants_to_include <- exp1_accuracy_by_participant %>% 
  filter(N == 480 & acc >= .8)

exp1_data_to_include <- exp1 %>% 
  filter(source %in% exp1_participants_to_include$source & participant %in% exp1_actual_participants$PROLIFIC_PID) %>% 
  mutate(
    StimulusType = StimulusType %>% factor(levels = c("NW", "WORD"), labels = c("Nonword", "Word")), 
    Condition = Condition %>% factor(levels = c("ID", "UN"), labels = c("Identical", "Unrelated")), 
    PrimeDuration = PrimeDuration %>% factor(levels = c(33, 50), labels = c("33 ms", "50 ms")), 
    rt = rt * 1000 # Convert RT to milliseconds
  )

# -------------------------------------------------------------------------
# 3. Contrast Coding
# -------------------------------------------------------------------------
contrasts(exp1_data_to_include$Condition) <- c(-.5, .5)
contrasts(exp1_data_to_include$PrimeDuration) <- c(-.5, .5)

# -------------------------------------------------------------------------
# 4. Prior Specification
# -------------------------------------------------------------------------
# Setting priors for the classical model (via {cogmod}):
#   - mu submodel (identity link): typical RT intercept centered around 500 ms, effects centered around 0.
#   - tau submodel (log link): intercept centered at log(100 ms), effects centered around 0 on the log scale.
#   - sigma submodel (log link): intercept centered at log(60 ms).
priors_classical <- c(
  # Gaussian location mu: Intercept & effects
  prior(normal(500, 100), class = "Intercept"),
  prior(normal(0, 100), class = "b", coef = "Condition1"),
  prior(normal(0, 100), class = "b", coef = "PrimeDuration1"),
  prior(normal(0, 100), class = "b", coef = "Condition1:PrimeDuration1"),
  
  # Exponential tail tau (log scale): Intercept & effects
  prior(normal(log(100), 0.5), class = "Intercept", dpar = "tau"),
  prior(normal(0, 0.5), class = "b", dpar = "tau"),
  
  # Gaussian SD sigma (log scale): Intercept
  prior(normal(log(60), 0.5), class = "Intercept", dpar = "sigma")
)

# -------------------------------------------------------------------------
# 5. Data subset passed to brm()
# -------------------------------------------------------------------------
data_fit <- exp1_data_to_include %>% 
  filter(corr == 1 & StimulusType == "Word" & rt > 250 & rt < 1800)

# -------------------------------------------------------------------------
# 6. Fit Classical Ex-Gaussian model
# -------------------------------------------------------------------------
# Submodels:
#   - rt (mu): Gaussian location parameter
#   - tau: Exponential component (tail)
#   - sigma: Gaussian standard deviation (kept constant across conditions using ~ 1)
blmm_exp1_classical_rt <- brm(
  data = data_fit, 
  formula = bf(
    rt ~ Condition * PrimeDuration + (1 + Condition * PrimeDuration|source) + (1 + Condition * PrimeDuration|Target), 
    tau ~ Condition * PrimeDuration + (1 + Condition * PrimeDuration|source) + (1 + Condition * PrimeDuration|Target),
    sigma ~ 1
  ),
  warmup = 1000,
  iter = 5000,
  chains = 4,
  prior = priors_classical,
  family = cogmod_exgaussian(
    link_mu = "identity",
    link_sigma = "log",
    link_tau = "log"
  ),
  stanvars = cogmod_exgaussian_stanvars(),
  init = 0, # start all parameters at 0 on the unconstrained scale
  cores = 4, 
  backend = "stanli",
  seed = 1234
)

# Save the classical model output
qs_save(blmm_exp1_classical_rt, file = "Angele_et_al_2022/blmm_exp1_classical_rt.qs2")
