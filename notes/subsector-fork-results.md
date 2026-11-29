# Subsector fork: do the within-metro findings hold by NTEE subsector?

*2026-11-28. Script: `R/notes/108_subsector_fork.R` (parts 1–4). Outputs: `D:/MV_CLEAN/build/data/followup/p11_*`.*

> **How to read.** The planned fork O2 (Data Construction Plan §9.3: all · human services · each NTEE major group) was never run in the multiverse. The D11 card fitted separate Poisson models for each subsector, but only in the 2022 cross-section. This note runs the fork where the paper now puts its weight, within metros. Partial r is the median over specifications. "ALL" is the sum of the 11 subsectors (unknown NTEE dropped). It is 98.8–100% of `n_filer_c3` in every year.

## What was run

- **Subsector panel.** Active c3 filers and spending by CBSA × year × the 11 NCCS groups, 2000–2022. The rules are the same as in `06_npo_assemble.R`: CORE through 2010, SOI 2011–19, e-file 2020+. Organizations are located through the nearest BMF snapshot, invalid NTEE codes are resolved with `resolve_ntee()`, and the $50k real floor applies. The human-services series reproduces `n_filer_c3_hs` and `exp_c3_hs` exactly in every year (ratio 1.000, log r = 1). Unknown NTEE ("UNU") is ≤ .1% of filers before 2010 and 1.2% in 2022. It was dropped, as planned.
- **Fork.** The run-v11 default-model, drop-none specifications for filers and spending, refitted once for each subsector with the engine unchanged (`mv_run_spec`, `MV_MODEL = lean`). That is 3,576 specifications per outcome (cs 1,928; pooled 1,072; within 288; within_long 288) × 12 outcomes = 42,912 fits. Every one fitted. Poisson and SAMI arms are included, and the SAMI arms drop zero metro-years: 58% for mutual benefit, 14–22% for international, hospitals and universities, and under 1% for the rest.

## Results

**1. In the cross-section, the subsector fork mostly confirms D11.** % BA and the pre-1970 endowment share the total's sign in 11 of 11 subsectors. Foundation assets, poverty and Medicaid share it in 10. Religion-related organizations again go their own way: % BA .09, growth +.09, religious HHI −.19.

**2. Within metros, the subsector split matters about as much as the identification arm.** Two quantities are about the same size:

- Within each arm, the subsector partial r differ from the 11-group total by .06 (within) to .08 (within_long) on average.
- For the total, moving from the cross-section to within shifts the median partial r by .09 for filers and .06 for spending.

Part of the subsector spread is noise. Subsector log densities move about twice as much from year to year (median SD of first differences .07–.22, against .06 for the total). They also carry more of their variance within metros (3–13%, against 1.2% for the total). The terms below, though, are concentrated in particular subsectors, with significance shares of 60–90% where they appear.

**3. Which subsectors carry the within-metro headline (filers, 2010–2022):**

| Term (total within r) | Carried by (median r; share of specs p < .05) | Against |
|---|---|---|
| Growth kernel (−.15) | Health −.11 (91%), human services −.10 (76%); negative in all 11 | none |
| % nonwhite (−.10) | Religion-related −.10 (64%), education −.08 (62%) | universities +.07 |
| % BA (+.08) | Human services +.13 (66%), public benefit +.08 (33%) | environment −.07 (51%), hospitals −.06 |
| Turnout (+.07) | Human services +.10 (62%), environment +.07 | mutual benefit −.08, health −.05 |

The growth kernel is the only filer term that is broad-based. The total's −.15 is stronger than any single subsector, as expected when the noise is independent across subsectors and the signal is shared. The other three headline terms come mostly from one or two subsectors.

**4. Spending within metros:**

- The Medicaid term (+.05 for the total in these specs; the findings deck's +.08 is over a wider set of v11 spending specs) is a health-subsector result: +.10 there, significant in 82% of specs, and +.05 in education.
- Human services carries a government term that the total hides. State-and-local government earnings are +.11 in human services (64% significant) and +.01 in the total.
- % nonwhite (+.07) and turnout (+.08) are also human-services results.

## Decisions (2026-11-28)

1. **Subsector is an estimand stratum, not a fork to cross into the main universe.** Crossing it would multiply run v11 by 12, to 5.2M specs. The question it answers is "which organizations respond?", not "how fragile is the estimate?" It sits with S1–S3 (outcome construct, identification, H&U exclusion), not with the arbitrary forks. Report it as a layer on the default-model specifications, as run here.
2. **Unknown NTEE is excluded** from subsector strata. At 1.2% of filers or less, it does not change any total.
3. **The full sector stays the headline outcome.** Within-metro findings are stated with the subsectors that carry them. The growth kernel can be called sector-wide. % BA, turnout and the government terms should be called human-services results, and Medicaid a health result.
4. **Human services and health are the two named subsectors** for within-metro claims. They carry most of the within-metro signal and have no zero metro-years (human services is 35% of filers). Religion-related stays a diagnostic stratum because it reverses several terms.
5. **D11's recommendation is extended to within-metro models.** Treat diversity, turnout and government-funding findings as subsector-specific until shown otherwise.

## Caveats

- NTEE is the organization's current or nearest-snapshot code, so reclassification over time adds within-metro noise to subsector series. It does not affect the total.
- Subsector SAMI arms drop zero metro-years, which changes the sample for small subsectors. The Poisson arms keep them.
- Only the default model (drop none) was run. Drop-one-block and measurement swaps by subsector were not.

## Full-multiverse strata: human services and health (2026-11-28, `R/multiverse/113_hq_subsector_strata.R`)

**What was run.**
- Following decision 4 above, the two named strata were run through the whole principled v11 grid: every op, every drop-one and the new corporate-HQ add-on block.
  - Human services: `n_filer_c3_hs`, `exp_c3_hs`.
  - Health excluding hospitals: NTEE E–H minus hospital codes, from the 108 subsector file.
- Each stratum takes the filer (`n_filer_c3`) and spending (`exp_c3`) specs with the outcome swapped: 176,976 specs, all fitted.
- The full sector comes from the same specs in run v11.
- Output: `$MV_BUILD/data/spec/run_principled_hq_strata/summary_strata*.csv`.

**Within metros (2010–2022): median partial r [share p < .05].**

| Term | Full sector | Human services | Health (excl. hospitals) |
|---|---|---|---|
| *Filers* | | | |
| Growth kernel, 10-yr | −.15 [.84] | −.10 [.69] | −.11 [.91] |
| % BA | .08 [.52] | .12 [.65] | .03 [.02] |
| Turnout | .07 [.36] | .10 [.63] | −.05 [.01] |
| % nonwhite | −.10 [.63] | −.04 [.28] | −.04 [.19] |
| Per-capita income (swap) | .10 [.65] | .09 [.65] | .08 [.35] |
| *Spending* | | | |
| S&L government earnings | .01 [.06] | .11 [.64] | .00 [.04] |
| Direct general expenditure (swap) | .05 [.23] | .09 [.66] | .01 [.04] |
| Medicaid transfers | .04 [.12] | .03 [.13] | .10 [.78] |
| Medical/maintenance transfers (swap) | .04 [.19] | .03 [.08] | .08 [.56] |
| Per-capita income (swap) | .06 [.38] | .12 [.72] | .05 [.49] |
| Turnout | .07 [.37] | .08 [.48] | .01 [.00] |

**Findings.** The default-model results of the subsector fork above hold across the whole multiverse, and they sharpen.

- **Human services spending follows direct government.** State-and-local payroll and direct general expenditure are significant in about two-thirds of specs, while the full sector shows nothing (.01).
- **Health spending follows indirect government.** Medicaid is significant in 78% of specs, and the medical-transfer swap in 56%. The full sector dilutes this to .04.
- **Health filers are a growth-lag story only.** The growth kernel is significant in 91% of specs (99% for the 5-yr kernel); every other term is close to 0.
- **Human services filers** carry the full sector's % BA and turnout terms, and are stronger on both.
- **% nonwhite (−.10 for the full sector) is in neither stratum.** It comes from elsewhere: religion-related and education organizations, per the fork above.

**Agreement with the full sector in the same specification.** Correlation of partial r over terms and specs:

| | Human services | Health |
|---|---|---|
| Filers, cs / pooled | .95 / .97 | .88 / .89 |
| Filers, within | .85 | .53 |
| Spending, cs / pooled | .80 / .78 | .80 / .78 |
| Spending, within | .61 | .39 |

Between metros, the strata tell the full sector's story. Within metros they tell their own.

**Decision.**
- Report these two strata in the findings as the "who responds" layer of the within-metro results.
- Government funding should be described by delivery channel: direct government → human services, Medicaid → health.
