
# install latest cmdstan
cmdstanr::install_cmdstan(version = '2.37.0')

# stanli runtime (brms backend = "stanli"); no-op if already installed
stanli::stanli_install()
