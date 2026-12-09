# Manuscript changes (revision)

Running log of changes made to `ms.qmd` and supporting files for the revision.
Changed prose in `ms.qmd` is **bolded** so reviewers can find it; changes
inside code chunks and table cells cannot be bolded and are listed here instead.

## 2026-12-09: Update to cogmod 0.3.6 API and switch to the stanli backend

### Why

{cogmod} renamed its ex-Gaussian functions and changed its link defaults
(v0.3.6, commit `00b5daf`). The paper had been written against v0.0.21
(commit `4b10ea5`), whose function names no longer exist. Separately, all
models now use `backend = "stanli"` (development {brms}, brms#1966) instead
of `cmdstanr`.

### cogmod API renames

| Old (v0.0.21)              | New (v0.3.6)                    |
|----------------------------|---------------------------------|
| `rt_exgaussian()`          | `cogmod_exgaussian()`           |
| `rt_exgaussian_stanvars()` | `cogmod_exgaussian_stanvars()`  |
| `rrt_exgaussian()`         | `rcogmod_exgaussian()`          |
| `link = ...` (for mu)      | `link_mu = ...`                 |

cogmod's default links are now **identity** for `mu` and **softplus** for
`sigma` and `tau`. Before, the paper said all three used softplus. We still
override `sigma` and `tau` to `log`, so the models and priors are unchanged.

### ms.qmd: prose (bolded in the text)

- **Classical Ex-Gaussian Parameterization, link-function paragraphs:**
  rewritten. They now describe the new defaults (identity for mu, softplus
  for sigma/tau). The claim that "mu must stay positive" is removed, because
  cogmod now treats mu as an unbounded location. The paragraphs explain why
  we override sigma/tau to log, and say that `link_mu = "identity"` is the
  default but is kept explicit.
- **Stan implementation paragraph:** rewritten. The cogmod likelihood no
  longer calls Stan's built-in `exp_mod_normal_lpdf()`. It is a custom Stan
  function that computes the same density on the log scale. It is injected
  via `cogmod_exgaussian_stanvars()`.
- **Footnote 2:** link now points to `R/model_exgaussian.R` at commit
  `00b5daf`. The old file `rt_exgaussian_brms.R` no longer exists.
- **New paragraph:** says the models are fit with the stanli backend, and
  that `backend = "cmdstanr"` is a drop-in alternative.
- **Footnote 1 (package versions):** brms 2.23.0 → **2.23.2** (GitHub dev),
  cogmod 0.0.21 → **0.3.6**, added **stanli 0.31.0** [@stanli].
- **Family name in text:** `rt_exgaussian()` → **`cogmod_exgaussian()`**
  (start of the Classical section and the parameterization comparison
  paragraph).
- **Reanalysis section:** added "(the {cogmod} default)" and "for the two
  scale parameters" to the sentence about the links.

### ms.qmd: code (not bolded)

- `lst-simulate-data`: `cogmod::rrt_exgaussian()` → `cogmod::rcogmod_exgaussian()`.
- `lst-fit-default`: `backend = "cmdstanr"` → `backend = "stanli"`.
- `lst-fit-classical`: `rt_exgaussian(link = "identity", ...)` →
  `cogmod_exgaussian(link_mu = "identity", ...)`; `rt_exgaussian_stanvars()` →
  `cogmod_exgaussian_stanvars()`; backend → `"stanli"`.
- `lst-fit-real-exp1`: same family/stanvars renames; backend → `"stanli"`;
  removed `threads = threading(2)` (within-chain threading is a CmdStan
  feature that stanli does not use); kept `init = 0`.
- `tbl-priors` note text: `rt_exgaussian()` → `cogmod_exgaussian()`.

### Other files

- `references.bib`: cogmod entry → version 0.3.6; added a `stanli` entry.
- `Angele_et_al_2022/final_data_analyses_brms_classical_exp1.R`: updated
  to the new API and the stanli backend. It also had a pre-existing mismatch
  with the paper and the committed fit: it used softplus links with
  response-scale priors on tau/sigma. It now uses the log links and priors
  the paper and saved fit use. Replaced the custom `init_classical()` starting
  values with `init = 0`, matching the paper listing. (Default random starting
  values were tried and left one chain stuck in warmup.) Added `seed = 1234`.
- `create_env_dev.R`: cogmod pinned to `00b5daf` (v0.3.6); brms moved from
  CRAN to GitHub `426188c` (v2.23.2, has the stanli backend); added stanli
  `f29a7cf` (v0.31.0).
- `README.md`: version table and backend instructions updated.

### Refits

- Simulation fits (`manuscript/fits/*.rds`) refit automatically on render
  (`file_refit = "on_change"`; family and backend changed). Checked
  2026-12-09: old and new fixed effects agree to within Monte Carlo error
  (e.g., classical Blur effect on mu 68.0 [41.0, 95.1] → 68.5 [40.0, 96.5];
  default Blur effect on mu 22.4 → 22.2; all log-scale terms within 0.01).
  No change to any substantive conclusion.
- The Experiment 1 classical fit (`blmm_exp1_classical_rt.qs2`, re-split into
  `.part001`–`.part004`) was refit with cogmod 0.3.6 + stanli + `init = 0`
  (4 chains × 5,000 iterations, about 25 min). Needed because the old object
  stored the family name `rt_exgaussian`, which cogmod 0.3.6 no longer
  provides post-processing methods for. Diagnostics: max R-hat 1.006, 0
  divergences, min bulk ESS ratio 0.048 (~770 draws).

### Results that changed (old → new render)

All differences are Monte Carlo error; no conclusion changed.

Simulation (classical model):

| Quantity | Old | New |
|---|---|---|
| mu, Clear | 477.3 [451.8, 502.0] | 476.9 [452.8, 502.6] |
| mu, Low-Blur | 545.3 [524.1, 567.3] | 545.4 [522.8, 568.5] |
| tau, Clear | 103.3 [76.3, 135.5] | 103.8 [76.7, 133.5] |
| tau, Low-Blur | 57.3 [37.0, 81.5] | 57.4 [35.9, 82.8] |
| mu contrast | 68.0 [41.0, 95.1] | 68.5 [40.0, 96.5] |
| tau contrast | −46.0 [−77.8, −14.3], pd 1.000 | −46.4 [−78.5, −14.4], pd 0.998 |

Experiment 1 (Angele et al.), contrasts quoted in the text:

| Quantity | Old | New |
|---|---|---|
| Relatedness on mu | 28.5 [24.7, 32.3] | 28.5 [24.7, 32.4] |
| Relatedness × Duration on mu | 17.1 [10.5, 23.8] | 17.0 [10.4, 23.7] |
| Relatedness on mu at 50 ms | 37.1 [31.9, 42.1] | 37.1 [32.0, 42.2] |
| Relatedness on tau at 33 ms | 1.9 [−5.3, 9.3], pd 0.699 | 2.0 [−5.3, 9.4], pd 0.701 |
| Relatedness on tau at 50 ms | 4.1 [−3.2, 11.2], pd 0.865 | 4.1 [−3.0, 11.2], pd 0.873 |
| Relatedness on tau (overall) | 3.1 [−1.9, 8.0], pd 0.889 | 3.1 [−1.8, 8.1], pd 0.894 |
| Prime duration on tau | −9.2 [−14.8, −3.7] | −9.2 [−14.8, −3.6] |
| Prime duration on mu | −3.1 [−6.4, 0.2], pd 0.969 | −3.1 [−6.5, 0.2], pd 0.967 |

Condition means in the Exp 1 table moved by ≤ 0.2 ms. The prime-duration
effect on mu stays just under the ~97% pd threshold, so the text needs no
change.

### Nix environment (2026-12-09)

- `default.nix` regenerated from `create_env_dev.R` with the rix snapshot
  date moved from 2026-06-22 to **2026-12-07**, the latest available. That
  snapshot ships R 4.6.2 instead of 4.6.0.
- New pins: cogmod `00b5daf` (0.3.6), brms `426188c` (2.23.2, GitHub dev),
  stanli `f29a7cf` (0.31.0). brms was removed from the CRAN package list.
- Regenerating with rix again pointed the GitHub-pinned packages' dependencies
  at the nixpkgs copies. Re-applied the fix from commit `4a06d89`, so
  bayestestR, datawizard, modelbased, parameters, performance and cogmod
  depend on the GitHub-pinned insight/datawizard/bayestestR/parameters. cogmod
  now also depends on the GitHub-pinned brms, which has the stanli backend.
- stanli's R package lives in the repo's `r/` subfolder, so its Nix block
  needs `postUnpack = "sourceRoot=$sourceRoot/r";`. rix doesn't add this, so
  re-apply it whenever `default.nix` is regenerated. Tested: the Nix-built
  stanli installs its runtime and samples inside Nix R (macOS). The Linux
  runtime it downloads needs only glibc >= 2.28 (C++ runtime compiled in), so
  it should load in Nix R on the Ubuntu CI runner.
- CmdStan removed from the build: `install_cmdstan.R` → `install_stanli.R`
  (shell hook; only runs `stanli::stanli_install()`, which does nothing if
  already installed). CI caches `~/.cache/R/stanli` instead of `~/.cmdstan`.
  The Dockerfile downloads the stanli runtime instead of building CmdStan.
  The `cmdstanr` R package stays in the environment, so readers who install
  CmdStan themselves can still use `backend = "cmdstanr"`.
- Dockerfile: fixed the stale `COPY ms ./ms` → `COPY manuscript ./manuscript`.
- README: stanli/brms-dev install instructions; CmdStan references removed;
  `ms/` → `manuscript/` paths; new CI section; notes on the two hand edits
  needed after regenerating `default.nix`.
- `nix-instantiate default.nix` evaluates cleanly; only nixpkgs deprecation
  warnings for `texlive.combine`. The full environment has not been built yet.

### Still to do

- Build the Nix shell once and re-render inside it. The package versions in
  footnote 1 and the README (e.g., R 4.6.1) come from the local R that
  rendered the paper, so update them if the Nix build's versions differ.
