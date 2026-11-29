# Corporate headquarters measures: construction, validation, and what they proxy

Nov 18, 2026 · build step `R/build/D_cov/28_cov_corporate_hq.R` → `data/cov/cov_corphq.csv`, `data/cov/cbsa/cbsa_corphq.csv`, `data/cov/cov_corphq_codebook.csv` (+ firm-year file `sec_hq_firm_year.csv.gz`) · per-100k rates in step 30 · analysis `R/notes/106_corporate_hq_correlates.R` → `$MV_BUILD/data/diagnostics/corphq_*.csv` · sources `inputs/sec-edgar/SOURCE.md`, `inputs/census-cbp/SOURCE.md`.

## Measures

| Variable | What | Years |
|---|---|---|
| `hq_pub` | SEC registrants whose latest annual report that year (10-K family incl. 10-KSB, 20-F, 40-F; no amendments) gives a US business address in the county | 2000–2024 |
| `hq_pub_large` | The subset with large-accelerated-filer status (FSDS `afs = 1-LAF`, public float ≥ $700M) | 2011–2024 |
| `cbp_hq_est` | CBP establishments in NAICS 551114 (corporate, subsidiary and regional managing offices) | 2000–2023 |
| `cbp_hq_est100` | 551114 establishments with 100+ employees | 2000–2023 |
| `cbp_hq_emp` | 551114 employment, suppressed cells imputed | 2000–2023 |
| `*_per100k` | `hq_pub`, `hq_pub_large`, `cbp_hq_est` per 100k residents (step 30) | |

Flags: `cbp_hq_emp_imp` and `cbp_hq_est100_imp` are the imputed or allocated parts. `cbp_hq_nosmall = 1` from 2017, when CBP stops publishing cells under 3 establishments; those cells count as 0.

### Rules

- **One location per CIK-year.** The latest annual report filed in the calendar year sets the location.
- **Address source.**
  - From 2009Q2 the address comes from FSDS `sub.txt`.
  - Otherwise it comes from the filing's SEC header (`.hdr.sgml`, falling back to the full `.txt`).
  - 251,867 annual filings; every one has an address record.
  - 7 headers still failed after four retries (SEC 502/504 errors) and were dropped, one in each of 2003Q3, 2005Q4, 2006Q4, 2012Q3, 2017Q1, 2019Q2 and 2023Q1.
- **Exclusions.**
  - Non-US addresses.
  - SIC 6189 (asset-backed), 6221 (commodity pools), 6770 (blank checks/SPACs), 8888 (foreign governments) and 9995 (non-operating shells). These remove roughly 500–2,300 US CIK-years a year; the peak is 2005–07, from asset-backed securitization trusts.
- **Geocoding: ZIP to county.**
  - The 2010 ZCTA relationship file first (largest population part), then the 2020 file, then the modal BMF county for ZIPs that are not ZCTAs.
  - Then Connecticut planning regions and 2023 county recodes.
  - 461 of 184k firm-years are not geocoded.
- **CBP adjustments.**
  - From 2017, withheld size classes are allocated from national withheld counts, raked so the counties do not exceed the national total.
  - Suppressed employment is imputed from class counts times national mean employment per establishment, clamped to the flag range.
  - Counties are moved to 2023 geography.

## Validation

**Top metros, 2023 (hq_pub / large / CBP establishments).**

| Metro | hq_pub | large | CBP est. |
|---|---|---|---|
| New York | 741 | 224 | 2,335 |
| Boston | 321 | 108 | 805 |
| San Francisco | 315 | 144 | 837 |
| Los Angeles | 298 | 89 | 1,652 |
| Houston | 218 | 75 | 994 |
| Dallas | 204 | 84 | 1,491 |
| Miami | 185 | 38 | 618 |
| Chicago | 170 | 87 | 1,380 |
| Washington | 151 | 68 | 1,222 |

New York, Houston, Dallas, Chicago and the Bay Area (San Francisco plus San Jose's 130) are all at the top, as expected.

**Trends.**
- Public-company HQs fall from 11,064 (2000) to 5,071 (2020), then rise a little to 5,432 (2023). This matches the known halving in the number of US-listed companies, followed by the 2021 IPO wave.
- Large filers rise from 1,270 (2011) to about 2,000.
- CBP 551114 establishments rise from 36.5k (2000) to 47.7k (2017), then drop to 40.3k (2023). Part of that drop is the 2017 small-cell change.
- 551114 employment grows steadily, from 2.70M to 3.69M.

**EDGAR vs CBP across metros.**
- Log counts correlate 0.85–0.89 every year.
- Large filers vs CBP 100+ establishments correlate 0.86–0.89.
- Per-100k densities correlate only 0.06–0.46 (Pearson) and about 0.4 (Spearman). This is driven by registered-agent addresses: Carson City NV had 36 public "HQs" in 2010, 65 per 100k, and Reno and Las Vegas are also high. A small firm that gives its registered agent's address as its business address is counted there. Use `hq_pub_large`, or the SAMI (log) form, when outliers matter.

## Is corporate HQ a distinct variable or a proxy?

**Method.**
- Metros only.
- Every HQ measure is in SAMI form: `flog(x, pop)`, residualized on log P by year.
- Comparison variables are in model form.
- Correlations are computed three ways:
  - between metros: metro means;
  - within: metro-demeaned;
  - two-way: metro- and year-demeaned.

### Between metros: a moderate "affluent economic centre" proxy, but mostly distinct

Correlations with size-adjusted public-company HQs (`hq_pub`) and CBP managing offices (`cbp_hq_est`):

| Construct | Variable | hq_pub | cbp_hq_est |
|---|---|---|---|
| Foundations | Private foundations (SAMI) | .54 | .44 |
| | Foundation grants (SAMI) | .47 | .51 |
| | Foundation assets (SAMI) | .45 | .47 |
| Economy / innovation | Real GDP (SAMI) | .49 | .47 |
| | Patents (SAMI) | .50 | .23 |
| Income | Per-capita income | .47 | .31 |
| | Median HH income | .38 | .14 |
| | Poverty rate | −.44 | −.28 |
| Education | Share BA | .35 | .19 |
| Social capital | Rupasingha index | .27 | .49 |
| | Associations (SAMI) | .15 | .50 |
| | Turnout | .31 | .32 |
| Generosity | Itemized contributions (SAMI) | .31 | .24 |
| | Contributions / AGI | .06 | .10 |
| Inequality | Gini | .09 | .01 |
| Market concentration | Nonprofit revenue CR4 | −.18 | −.21 |
| Nonprofit outcome | 501(c)(3) filers (SAMI) | .44 | .46 |

- **Foundations, GDP and income.** HQ density is clearly tied to these (r ≈ .45–.55).
- **Social capital.** The CBP measure also tracks social capital; the EDGAR measure does not.
- **Generosity, inequality and market concentration.** HQ density is nearly unrelated to generosity as a share of income and to inequality, and weakly negative with nonprofit market concentration.
- **No single proxy.** No comparison variable reaches .55.
- **R² on the 13 lean-model covariates.** These explain 27% (`hq_pub`), 27% (`hq_pub_large`) and 42% (`cbp_hq_est`) of the size-adjusted cross-metro variation. Most of what distinguishes HQ metros is not in the current model.
- **The two sources agree only moderately once size is removed.** `hq_pub` vs `cbp_hq_est100` r = .42. Large filers vs all public filers r = .69.

### Within metros: no signal

- **Little within variation.** Only 15–29% of each HQ measure's SAMI variance is within metros.
- **Within correlations are near zero.** Within-metro and two-way correlations with every comparison variable are |r| ≤ .09. The few that reach .13 are large filers with GDP and pay.
- **The same holds on 2000–2016.** On the pre-2017 CBP series the largest |r| is .11.
- **The two sources disagree within metros.** EDGAR vs CBP within-metro r = .03–.04. Year-to-year change in a metro's HQ count is mostly churn and measurement noise, not a shared signal.
- **The lean covariates do not explain it either.** They explain 2–6% of the two-way variation.

### Answer

- **Between metros.** Corporate HQ concentration is a partial proxy for economic weight and wealth: GDP, income, patents and, above all, foundations. It is not a proxy for generosity, inequality or market concentration. It keeps a large distinct component, roughly 60–70% of its size-adjusted variance after the lean covariates.
- **Within metros.** It carries no usable signal. In fixed-effects models it would add noise, not identification.
- **How to use it.** Use it as a cross-sectional (between-metro) covariate, preferably `hq_pub_large` or CBP 100+ establishments, which are less exposed to shells and registered agents. Its overlap with foundation assets (.45) is worth noting if both enter the model.

## Does HQ add anything to the lean model? (added 2026-11-28, `R/notes/107_corporate_hq_addone.R`)

**Test.**
- Each HQ measure (SAMI form) is added one at a time to the 13-covariate lean model, the same way `R/paper/95` tested market concentration.
- Common sample: 385 metros, 2011–2022 (4,620 metro-years). It starts in 2011 because `hq_pub_large` does.
- Three specifications: cross-section 2022 (robust SEs); pooled with year FE and a log P slope by year (metro-clustered SEs); within, with metro and year FE.
- Outcomes are the filer, grassroots and spending SAMIs.
- Prospective test: the 2012–2022 change in each SAMI, regressed on the 2012 HQ measure, the 2012 SAMI and the 2012 lean covariates.
- Outputs: `$MV_BUILD/data/diagnostics/corphq_addone_{models,summary,change}.csv`.

Baseline lean R²:

| Outcome | cs | pooled | within |
|---|---|---|---|
| Filers | .79 | .78 | .07 |
| Grassroots | .62 | .62 | .11 |
| Spending | .48 | .52 | .03 |

**Partial r of the added measure** (cs / pooled / within); ** = p < .01, * = p < .05:

| Measure | Filers | Grassroots | Spending |
|---|---|---|---|
| Public-company HQs (EDGAR) | .01 / .00 / .00 | −.01 / −.03 / .07 | −.04 / −.02 / −.03 |
| Large public HQs (EDGAR) | −.01 / −.07 / .05 | −.08 / −.14** / .03 | −.01 / −.03 / .06 |
| CBP 551114 establishments | .18** / .24** / .07 | −.01 / −.04 / −.01 | .16** / .20** / −.02 |
| CBP 551114, 100+ employees | .18** / .12* / .04 | −.07 / −.15** / .01 | .20** / .22** / −.02 |
| CBP 551114 employment | .13* / .10 / .02 | −.12* / −.18** / .00 | .20** / .22** / .00 |

**Fit and stability.**
- ΔR² is at most .011 for filers and grassroots, and .013–.027 for spending.
- Within-metro ΔR² is ≤ .001.
- No lean term's partial r moves more than .06; foundation assets gives up the most.
- The VIF of the HQ measure is 1.3–1.6, and the model's maximum VIF stays at 4.5.

**Prospective change, 2012–2022.**
- No HQ measure predicts the change in any outcome.
- |partial r| ≤ .10; the smallest p is .06.

**Reading.**
- **The EDGAR measures add nothing.** Public-company HQ counts have partial r ≈ 0 given the lean set. Large public HQs show one negative pooled grassroots term (−.14), which is not there in the 2022 cross-section.
- **The CBP managing-office measures are modestly related.** Given the lean set they go with more filers and more spending across metros (partial r .12–.24) and with fewer grassroots (non-filing) organizations (−.12 to −.18 for employment and 100+ offices).
  - The spending link is partly mechanical. Metros that concentrate corporate managing offices also house the national and regional offices of large nonprofits, which report their whole budgets at the HQ.
  - The filer-positive, grassroots-negative pattern looks like formalization: more organizations file, rather than more organizations exist. It does not look like more overall supply.
- **It adds nothing within metros or over time.** The within and change tests are null.

**Recommendation.**
- Do not add HQ to the lean default. The gain is ΔR² ≤ .01 for filers and grassroots, with no within-metro or prospective signal.
- If corporate presence is wanted as a construct, CBP 551114 100+ establishments is the one to use: it is the cleanest and least exposed to shells. Use it as a multiverse/robustness supply term in the cross-section and pooled specifications, and treat its spending association as partly mechanical.

## What explains HQ density, and through what channel does it work? (added 2026-11-28, `R/notes/109_corporate_hq_mechanisms.R`)

**Functional form.**
- All measures are counts. Their SAMIs (log count with the `flog` floor, residualized on log population by year) are size-adjusted densities.
- `hq_pub`: public registrants. `hq_pub_large`: large accelerated filers, a size threshold (public float ≥ $700M), not a value. CBP: 551114 establishments, those with 100+ employees, and employment.
- Firm value (market cap or public float) is not in the build. Public float is an XBRL fact (`dei:EntityPublicFloat`), available from FSDS `num.txt` or the SEC frames API.

Same sample as 107 throughout: metros, 2011–2022, with 2022 as the cross-section. Outputs are `$MV_BUILD/data/diagnostics/corphq_mech_*.csv`.

### A. Determinants: which covariates explain HQ density?

The table gives partial r of each lean covariate, with HQ density (SAMI) as the outcome (cs 2022 / pooled).

| Covariate | CBP 100+ | Large public | All public |
|---|---|---|---|
| Foundation assets | .19 / .20 | .21 / .22 | .16 / .18 |
| Poverty | −.14 / −.23 | −.10 / −.22 | −.13 / −.25 |
| % 65+ | −.22 / −.14 | −.11 / −.11 | −.09 / −.12 |
| Growth kernel, 10-yr | −.19 / −.15 | −.03 / −.08 | .02 / .08 |
| % nonwhite | −.17 / −.18 | −.03 / −.04 | −.10 / −.16 |
| Gini | .07 / .13 | .06 / .19 | .11 / .21 |
| S&L gov. earnings | −.11 / −.11 | −.10 / −.11 | .01 / .07 |
| % BA | −.01 / −.04 | .11 / .04 | .06 / −.02 |

- **R² on the lean set:** .35 / .27 (CBP 100+), .21 / .21 (large public), .23 / .24 (all public).
- **R² with the wealth items added:** .40 / .33, .28 / .28 and .32 / .30. Among those items, GDP (SAMI, partial r .22–.24 for CBP) and foundation grants carry the gain.
- **Profile of an HQ metro:** wealthy in foundations, low poverty, fewer retirees, slower recent growth (older established centers), and less public employment.
- Two-thirds or more of the variation is unexplained.

### B. Measurement model: does HQ belong to the wealth construct?

This is a one-factor model of the R/paper/94 wealth items (2022, items residualized on log P).

- **Existing item loadings:**
  - foundation grants .97
  - foundation assets .95
  - number of foundations .73
  - private wage bill .63
  - per-capita income .61
  - itemized contributions .42
  - GDP per worker .36
- **HQ loadings:** .42 (CBP 100+), .44 (large public), .42 (all public).
- **Effect on the construct:** adding HQ lowers the PC1 share from .59 to .55 and leaves α at .88.
- **Strongest single link:** HQ correlates most with the private wage bill (.58 for CBP 100+), then foundation grants (.40).

HQ is a weak indicator of the wealth factor. Its uniqueness is about .8, so most of its variance is not shared wealth. As a measurement-model item it adds little, because the factor is defined by foundations. It would fit better in a narrower "corporate economy" construct with private wages and GDP than in philanthropy-defined wealth.

### C. Channels

C1 asks whether HQ predicts each channel variable, given the lean set. Cells give the partial r of CBP 100+ (cs / pooled / within); ** = p < .01, * = p < .05.

| Channel | Variable | CBP 100+ |
|---|---|---|
| Elite social capital | Golf clubs (SAMI, 2014) | −.02 / .09 |
| | Business, civic, professional associations | \|r\| ≤ .04 |
| Philanthropy | Foundation grants | .11* / .20** / .01 |
| | Contributions received by 501(c)(3)s | .09 / .11* / −.01 |
| | Itemized individual contributions | .08 / .08 / −.01 |
| Professionalization | Filing rate (filers / registered) | .21** / .23** / .01 |
| | Nonprofit employment, BLS (SAMI) | .21** / .24** / .06 |
| | Revenue per filer | .16** / .19** / −.04 |
| | Nonprofit pay per worker | .10 / .14** / .03 |
| | Average private pay | .22** / .26** / .06 |

The association counts are observed only in 2014, so they are treated as fixed and have no within cell. The EDGAR measures show the same pattern, but weaker. Large public HQs relate to foundation grants (.24 pooled), not to the filing rate (.07).

C2 adds each channel variable to lean + CBP 100+ and records the HQ partial r before and after (pooled):

| Channel added | Filers | Grassroots | Spending |
|---|---|---|---|
| None | .12 | −.15 | .22 |
| Golf clubs / associations | .10–.14 | −.14 to −.15 | .22–.23 |
| Foundation grants | .12 | −.13 | .22 |
| Contributions received | .07 | −.15 | .17 |
| Filing rate | −.04 | −.04 | .14 |
| Nonprofit employment (BLS) | .10 (from .18) | −.11 | .11 (from .22) |
| Revenue per filer | .11 | −.13 | .12 |

Where the sample changes, the "before" value is on the BLS sample and shown in parentheses. The cross-section gives the same picture: the filing rate takes filers from .18 to .05 and grassroots from −.07 to .05.

Reading:
- **Elite social capital (clubs and associations): no support.** HQ is unrelated to golf clubs and civic, business or professional associations, and none of them absorbs HQ. These are counts of venues, not elite ties or board interlocks, which the data do not have.
- **Philanthropy: partial.** HQ metros receive more foundation grants. Contributions received absorb about a quarter of the spending link and about 40% of the filer link. Individual itemized giving plays no role. Corporate giving itself is not observed, since corporate foundations are not separated in the foundation data.
- **Professionalization / formalization: strongest.** HQ metros have a higher share of registered charities that file (≥ $50k), more revenue per filer, and more nonprofit employment. The filing rate absorbs the HQ association with filers and grassroots almost entirely, and nonprofit employment halves the spending link.
  - Part of this is arithmetic: filers = registered × filing rate, and grassroots = registered − filers.
  - What the decomposition shows is that HQ is unrelated to the number of registered charities and related only to how many of them reach filing scale.

### D. Subsectors: a "Golfing Alone" check

Marquis, Davis & Glynn (2013, *Organization Science* 24(1)) studied 100 large communities, 1987–2002. They found that corporate density grew elite-oriented nonprofits (arts, culture, education) but not social welfare organizations. In their account the effect runs through elite mobilization, pooled corporate resources and local giving norms (the Minneapolis Five Percent Club), and is stronger where community structures organize the elite.

Here the outcomes are BMF registered public charities by subsector. Partial r of HQ (cs / pooled / within / 2012–22 change):

| Subsector | CBP 100+ | Large public |
|---|---|---|
| Arts (A) | .07 / −.09 / −.03 / .03 | −.08 / −.14** / −.05 / .05 |
| Education excl. higher ed (B) | .02 / −.05 / −.05 / −.03 | .00 / −.06 / .09 / −.08 |
| Human services (I–P) | .05 / .01 / .07 / −.09 | .01 / −.04 / .02 / −.11* |
| All other | −.06 / −.09 / .03 / −.02 | −.08 / −.13* / .02 / −.04 |

There is no elite-subsector tilt in 2011–2022. Registered counts are unrelated to HQ density in every subsector, and large public HQs are, if anything, negative for arts. This is consistent with their own argument that corporate delocalization was eroding the local elite link. It does not test their conditional (elite-network) claim, and their outcome was growth over 1987–2002.

### Conclusion

- **HQ density predicts how large nonprofits are, not how many there are.** HQ metros have the same number of registered charities, but more of them reach filing scale, with more revenue and more paid staff. That fits professionalization, labour-market spillovers and some institutional philanthropy (foundation grants). It does not fit elite social capital or elite-oriented subsector growth.
- **Use in the model.**
  - HQ is not a strong item for the wealth measurement model (loading about .4).
  - It is not a needed lean covariate (ΔR² ≤ .01 for counts).
  - It is a reasonable mediator or moderator to study for spending and the filing rate.

## What the HQ measures represent (measurement notes, added 2026-11-28)

The four measures share a name, "headquarters", but capture different things.

| Measure | Unit | What it weights | What it misses |
|---|---|---|---|
| `hq_pub` | SEC registrant whose 10-K business address is in the county | Every listed firm equally: a $50M microcap counts the same as Apple | Private firms; division and regional offices; firms filing from a registered agent's address |
| `hq_pub_large` | `hq_pub` firms with large-accelerated-filer status (float ≥ $700M) | Size above a threshold | Variation above the threshold |
| `hq_float` (new) | Summed public float of `hq_pub` firms, nominal USD | Market value held by outside investors, i.e. the economic scale of the listed firms run from the metro | Private firms; insider-held equity; it is the location of control, not of the owners, who are dispersed |
| `cbp_hq_*` | NAICS 551114 establishments (all, 100+ employees) and employment | Managing offices of public and private firms, including subsidiary and regional offices: a count of corporate management workplaces | Firm size and value; single-unit firms, whose management is not a separate establishment |

How the literature reads HQ presence:

- **Where headquarters locate.**
  - Headquarters cluster in large metros. They gain from nearby business-service suppliers and from other headquarters, which is a reason to measure them size-adjusted ([Davis & Henderson 2008](https://econpapers.repec.org/RePEc:eee:regeco:v:38:y:2008:i:5:p:445-460)).
  - The largest metros held about two-thirds of large-company headquarters through the 1990s ([Klier & Testa 2002](https://ideas.repec.org/a/fip/fedhep/y2002iqiip12-26nv.26no.2.html)).
- **HQs as local givers.**
  - In the Twin Cities, firm size, performance and CEO ties to local philanthropic leaders predicted corporate giving in both 1979–81 and 1987–89 ([Galaskiewicz 1997](https://experts.arizona.edu/en/publications/an-urban-grants-economy-revisited-corporate-charitable-contributi/)).
  - Firms' social action takes on the norms of their headquarters community ("community isomorphism"; [Marquis, Glynn & Davis 2007](https://ecommons.cornell.edu/entities/publication/0c5cd034-2af5-4124-bc56-0c1d9c790d55)).
  - Local events produce short bursts of giving by Fortune 1000 HQ firms. The bursts are stronger where the business community is cohesive ([Tilcsik & Marquis 2013](https://ecommons.cornell.edu/bitstream/1813/36457/1/TilcsikMarquis2013.pdf)).
  - Corporate density favoured elite-oriented nonprofits, 1987–2002 ([Marquis, Davis & Glynn 2013](https://ideas.repec.org/a/inm/ororsc/v24y2013i1p39-57.html)).
- **HQs as concentrations of high earners.** In a city panel, one more public-company HQ adds about $3–10M a year in contributions to local nonprofits, with no crowd-out of government grants ([Card, Hallock & Moretti 2010](https://davidcard.berkeley.edu/papers/corp%20effect%20charities.pdf)). Their evidence points to the larger number of high earners (over $100k) more than to direct corporate gifts.

These readings imply different measures:
- a "grants economy" reading (corporate resources, firm-level decisions) calls for firm value or size: `hq_float`, `hq_pub_large`;
- a labour-market reading (managers and professionals, their earnings and their volunteering) calls for managing-office employment: CBP 551114.

The tests below compare them.

## Firm value and corporate foundations (added 2026-11-28, `R/notes/110_corporate_hq_value_foundations.R`)

### New measure: public float (step 28, section A6)

- **Source and timing.** `hq_float` sums `dei:EntityPublicFloat` (SEC XBRL frames API) over each year's `hq_pub` firms, in the year the report was filed. The float is measured mid-year, before filing. Per capita it is `hq_float_pc` (step 30).
- **Cleaning.** About 1.5% of facts are mis-scaled, mostly by 1000. They are repaired or dropped with three checks: implied price per share, float against total assets, and the firm's own median.
- **Validation.**
  - The 2022-report total is $44T, against roughly $45–50T of US market capitalization in mid-2021.
  - The largest values are Apple $2.8T, Microsoft $2.5T, Amazon, Alphabet, Meta, Tesla, Berkshire.
- **Coverage.** 86% of `hq_pub` firm-years from 2012; 2011 lacks small filers.
- **Concentration.** Float is extremely concentrated. In 2022, San Jose alone holds about $8.0T ($4.1M per resident), New York $5.4T and Seattle $4.8T.
- **Relation to the counts.**
  - Between metros (2022, SAMI), float correlates .76 with large public HQs, .74 with all public HQs and .34 with CBP 100+.
  - Within metros the correlations are .40, .47 and .02, and 16% of float variance is within-metro.

### E. Does firm value predict spending, or its growth, better than counts?

**No.** Common sample: 385 metros, 2011–2022.

The table gives the partial r of each HQ measure added to the lean model (cs / pooled / within); ** = p < .01, * = p < .05.

| Measure | Filers | Grassroots | Spending |
|---|---|---|---|
| Public float | −.02 / −.06 / .07 | −.08 / −.12* / .01 | −.01 / −.02 / .05 |
| Large public HQs | −.01 / −.07 / .05 | −.08 / −.13** / .03 | −.01 / −.03 / .06 |
| All public HQs | .01 / .00 / .00 | −.01 / −.03 / .07 | −.04 / −.02 / −.03 |
| CBP 551114, 100+ | .18** / .12* / .04 | −.07 / −.15** / .01 | .20** / .22** / −.02 |

- **Effect size.** ΔR² for float is ≤ .006 in every cell.
- **Float and CBP together.** CBP stays at .21–.23 for spending and float stays near zero. The spending signal belongs to managing-office presence, not to the market value of listed firms.

**Growth, 2012–2022.** Each outcome's change is regressed on the 2012 HQ measure, the 2012 outcome level and the 2012 lean covariates. Long difference = the 2012–22 change in HQ.

| Outcome | Float | Large public | All public | CBP 100+ |
|---|---|---|---|---|
| Log growth, real spending | −.02 | −.02 | .01 | .06 |
| Spending SAMI change | −.03 | −.02 | .00 | .06 |
| Spending SAMI change, long difference | .07 | .09 | .02 | .06 |
| Log growth, filers | −.08 | −.08 | −.03 | −.04 |
| Filers SAMI change, long difference | .10* | .07 | .07 | .13* |

- No HQ measure predicts spending growth: none reaches |r| = .10, and none is significant.
- Firm value does no better than the number of HQs, and neither does better than CBP 100+.
- Growth in float and in managing offices goes with a slight relative gain in filers (long difference, r ≈ .10–.13).

### F. Separating corporate foundations from other private foundations

The IRS data have no sponsor field. Candid's company-sponsored flag is proprietary. NTEE T21 ("corporate foundations", the code the [NCCS handbook](https://urbaninstitute.github.io/nccs-handbook/standard-10.html) uses for them) proves unreliable here: the largest T21 foundations include the Wyss, Freedom Together, Fairholme and MacMillan family foundations.

The main definition therefore uses name evidence:
- **SEC:** the foundation name, minus foundation words, equals an SEC registrant name, minus legal suffixes, in the same state. One-word surnames are excluded, plus three manual exclusions: William Penn, Allegheny, Quantum.
- **SUF:** a corporate suffix just before "foundation" ("Merck Company Foundation", "Eastern Bank Charitable Foundation").

The result is 1,155 foundations: Coca-Cola, Humana, Pfizer, Caterpillar, Bank of America, MetLife, AbbVie, Bristol-Myers Squibb, Visa, Goldman Sachs and others. A broad variant adds T21.

**Results.**
- **Size.** Corporate foundations hold about 1.2% of private-foundation assets and 2.5–4% of grants (broad: 2.4% and 6%), about $3.4bn of grants in 2022. The median metro has none.
- **Link to HQ density.**
  - HQ density predicts corporate foundation money more than other foundation money, and most clearly for large public HQs: partial r with corporate grants .31 / .37 (cs / pooled), with other grants .21 / .25.
  - Float gives .25 / .25 against .20 / .25. CBP 100+ shows no gradient.
- **Link to the outcomes.**
  - Corporate foundations do not carry the HQ association. Adding corporate grants leaves CBP 100+ unchanged (spending .19 / .21; filers .18 / .11).
  - Splitting the lean foundation-assets term shows the foundation effect is non-corporate. Other foundation assets: filers .19 / .21, spending .07 / .11*. Corporate foundation assets: .02–.07, n.s.

**Reading.** Corporate foundations are real and they locate with large public HQs, but they are too small to be the channel. Direct corporate giving does not pass through a foundation and is not in these data. Of what is observable, HQ density works through the managing-office labour market (CBP 551114 employment, private wages, professionalization: section C of 109), consistent with Card, Hallock & Moretti's high-earner channel. It does not work through the market value of listed firms or through company foundations.

### Bottom line for the model

- `hq_float` is built and documented, but it adds nothing to the lean model, in levels or in growth.
- If a corporate measure is kept for robustness, CBP 551114 (100+ employees) is the one with signal.
- The foundation term in the lean model is non-corporate foundation wealth. Corporate foundations could be dropped from it, or reported separately, without changing results.

## G. Subsector filers and spending: is there an elite tilt? (added 2026-11-28, `R/notes/111_corporate_hq_subsector.R`)

Part D used BMF registered counts in four groups. This part uses 990 filer counts and spending for all 11 NCCS subsectors, built in `R/notes/108` part 1. The human-services series matches the live panel's `n_filer_c3_hs` to within .03% in every year.

**Models.**
- Poisson PML with log P, so the zeros are kept.
- Each HQ measure is entered alone (log P + HQ) and then with the 13 lean covariates.
- Three arms: cross-section 2022, pooled 2011–2022, and within (metro + year FE).
- Growth: 2012–22 log growth on the 2012 HQ measure, and on the 2012–22 change in HQ.
- Sample: 385 metros. Outputs: `$MV_BUILD/data/diagnostics/corphq_sub_{levels,summary,growth}.csv`.

**Partial r of HQ, filers: alone → with the lean set** (cs / pooled); ** = p < .01, * = p < .05.

| Subsector | CBP 100+ | Large public HQs | Public float |
|---|---|---|---|
| All 11 | .28** → .14** / .24** → .08 | .33** → .01 / .28** → −.05 | .29** → −.04 / .28** → −.07 |
| Arts | .16** → .04 / .13* → −.04 | .25** → −.09 / .21** → −.14** | .20** → −.07 / .17** → −.14** |
| Education (excl. universities) | .26** → .21** / .21** → .13* | .35** → .09 / .28** → −.01 | .29** → .06 / .26** → .02 |
| Universities | .21** → .00 / .23** → .08 | .18** → −.05 / .16** → −.01 | .20** → .01 / .19** → .03 |
| Human services | .34** → .17** / .30** → .14** | .30** → .06 / .25** → .01 | .28** → .00 / .28** → −.01 |
| Hospitals | .24** → .13* / .22** → .12* | .06 → −.04 / .11* → −.04 | .11* → −.02 / .13** → −.05 |
| International | .05 → −.11* / .04 → −.16** | .33** → −.10 / .24** → −.14** | .25** → −.15** / .22** → −.13** |

Spending gives the same picture. With the lean set, arts spending is negative for all three measures (−.07 to −.14) and international spending is −.13 to −.22.

**Findings.**
- **Not elite-specific.** On their own, all three measures go with more filers in nearly every subsector (.15–.35). Human services is as strong as the arts or stronger.
- **The lean set removes the association.**
  - The EDGAR measures (large public HQs, float) fall to about 0 in 10 of 11 subsectors.
  - CBP 100+ keeps a modest link for education, human services and hospitals (.12–.21). That is the formalization channel of part C, not an elite channel.
- **Arts reverses.** The elite subsector Marquis, Davis & Glynn emphasize turns negative given the lean set: −.14** pooled for large public HQs and for float. Corporate metros have the arts sector their wealth, education and foundations predict, or a little less.
- **Within metros it is close to null.**
  - Of the 72 within cells with the lean set, 7 reach p < .05, against 3.6 expected by chance.
  - One is a filer cell: environment, large public HQs .13. The other six are spending cells (.10–.13), mostly float: all 11 subsectors, hospitals, international and public benefit.
  - None is in the arts or education.
- **Growth.**
  - The 2012 HQ level predicts no elite-subsector growth. Arts is −.05 to .08; education filers are −.17**.
  - Growth in CBP managing offices goes with slightly faster filer growth: arts .11*, health .15**, human services .11*, all .13*. These are small effects.
- **No problems from adding it.**
  - No lean term's partial r moves by more than .08. The exception is international spending, at .11–.12.
  - Δ pseudo-R² is ≤ .002 for filers and ≤ .019 for spending.
  - Within-metro models are unchanged (moves ≤ .01).

**Reading.** The raw "Golfing Alone" association is there: HQ metros have more nonprofits, including arts organizations. But it is the association of HQ density with metro wealth, education and foundations, and it disappears, or for the arts turns negative, once those are in the model. No subsector shows a corporate effect that the lean set misses. CBP 100+ still goes with filing-scale organizations in education, human services and hospitals.

**Decision (2026-11-28).**
- Report HQ as a sensitivity analysis, as an add-on block in the multiverse, and not in the default model.
- Use the alone → with-lean table as the Golfing Alone sidebar.
- In the add-on block, CBP 100+ is the default measure, with large public HQs and float as swaps.
- Adding it creates no collinearity or inflation problems. It is kept out of the default only because it would change every v11 number for a term that is null within metros.

## H. What absorbs the HQ association? (added 2026-11-28, `R/notes/110` part H)

**Question.** Is the Golfing Alone effect absorbed by total foundation wealth because that total contains corporate foundations?

**Test.** HQ is entered alone (log P + HQ), then with one lean block at a time, then with the lean set minus one block. The foundation block is run three ways: total, non-corporate only, and corporate only. Outcomes are the filer and spending SAMIs; the years are those with foundation data (2011–15, 2019–22). Output: `corphq_absorb.csv`. The metro series of corporate and other foundation money is now saved as `corphq_corpfdn_metro.csv`.

**Partial r of HQ, filers** (cs / pooled):

| Model | CBP 100+ | Large public HQs | Public float |
|---|---|---|---|
| Alone | .38 / .37 | .34 / .33 | .33 / .32 |
| + foundation assets (total) | .23 / .21 | .13 / .09 | .14 / .13 |
| + non-corporate foundation assets | .23 / .21 | .15 / .11 | .15 / .14 |
| + corporate foundation assets | .33 / .30 | .24 / .21 | .25 / .24 |
| + heterogeneity | .27 / .24 | .24 / .21 | .23 / .21 |
| + need (poverty, % 65+) | .35 / .28 | .26 / .21 | .28 / .24 |
| + education (% BA) | .34 / .35 | .17 / .20 | .19 / .23 |
| + civic (turnout) | .32 / .30 | .27 / .24 | .24 / .23 |
| + pre-1970 endowment | .30 / .28 | .26 / .24 | .26 / .25 |
| Full lean set | .18 / .11 | −.01 / −.07 | −.02 / −.06 |
| Lean, foundations split | .18 / .11 | −.01 / −.08 | −.02 / −.07 |

Spending gives the same ordering.

**Findings.**
- **Foundation wealth absorbs the most, but it is non-corporate wealth.**
  - Total and non-corporate foundation assets absorb HQ equally (r = .992 between them). Corporate foundation assets alone absorb much less.
  - So total foundation density does not take up the HQ association because it contains corporate money. Corporate foundations are 1–4% of that money.
  - HQ metros are foundation-wealthy metros in general.
- **No single block carries it.**
  - For the EDGAR measures, dropping any one block from the lean set leaves HQ near 0: need, heterogeneity, foundations and education each absorb it on their own.
  - For CBP 100+, dropping a block raises HQ only to .16–.24, from .18.
- **Social capital (turnout) absorbs little.** Education absorbs the EDGAR measures (.34 → .17) but not CBP managing offices. Part C's professionalization channel shares variance with wealth and foundations rather than with education.

**Causal direction is not identified.**
- These models show that HQ density, foundation wealth, education, low poverty and professionalized nonprofits explain the same variation. They do not show which way any link runs.
- Possible directions:
  - headquarters may create foundations and professional staff;
  - foundation wealth, educated workforces and established institutions may attract headquarters;
  - a shared history of wealth may produce all of them.
- "Absorbed" means redundant in prediction, not unimportant as a cause.
- This is an open question in `site/10-next.qmd`.

**Measuring corporate philanthropy directly.**
- **Company foundations: built** (part F; name match to SEC registrants, 1,155 foundations). They are located by the foundation's address.
- **Not yet built:** company-foundation grants by recipient location, from the 990-PF grant schedule in the e-file XML (recipient name and address). This would show where corporate foundation money is spent, not where the foundation is registered.
- **Direct corporate giving** (outside foundations) is in no public data by place.
  - IRS SOI corporation statistics report the charitable deduction nationally, by industry.
  - CECP and Candid hold firm-level survey and company-sponsored data, which are not public.
  - A partial source: listed-company proxy statements disclose contributions to charities tied to directors.

**Decision (confirmed 2026-11-28).** HQ is an add-on sensitivity block in the multiverse, not a core covariate. CBP 551114 100+ is the default measure in the block, with large public HQs and public float as swaps. The Golfing Alone sidebar reports the alone → lean table (part G) and this absorption table.

## I. The multiverse add-on block (2026-11-28, `R/lib/42_corporate_hq.R`, `R/multiverse/113_hq_subsector_strata.R`)

**Block.** `corporate` is an add-on block with no default; each alternative adds one measure to the full lean model:
- `corporate:cbp100` (`cbp_hq_est100`)
- `corporate:large` (`hq_pub_large`)
- `corporate:float` (`hq_float`)

All three are type B (they follow the spec's predictor form). The block is opt-in (source the file after `40_multiverse.R`), and its specs come after the v11 grid, so v11 spec ids are unchanged. It has 54,252 specs over the 11 v11 outcomes (all forks, drop none), and all of them fitted.

**HQ term: median partial r [share p < .05]** (cs / pooled / within):

| Measure | Counts | Spending |
|---|---|---|
| CBP 100+ | .02 [.41] / .02 [.45] / .03 [.10] | .07 [.51] / .08 [.63] / .01 [.08] |
| Large public HQs | −.05 [.28] / −.07 [.44] / .02 [.06] | −.01 [.15] / −.02 [.24] / .06 [.12] |
| Public float | −.09 [.58] / −.12 [.69] / .06 [.15] | −.04 [.17] / −.05 [.32] / .05 [.16] |

**Effect on the lean terms (against the matched v11 default spec):**
- mean |change in partial r| ≤ .01;
- the term that moves most is foundation assets, at ≤ .03 on average;
- sign flips 2–4%, and significance changes 3–6%;
- within metros, changes are ≤ .01.

**Reading.**
- Across the multiverse, HQ is a small term.
- CBP managing offices keep a modest positive spending association between metros.
- The EDGAR measures lean negative for counts given the lean set. This is clearest for float: −.12 pooled, significant in 69% of specs. That is more negative than in the single SAMI model of part E (−.06); which forks drive it is not yet checked.
- Within metros, HQ is close to 0.
- It disturbs nothing else.
- In the human-services and health strata it is close to 0 everywhere (|median| ≤ .04).

That supports reporting it as a sensitivity block and leaving it out of the core model.
