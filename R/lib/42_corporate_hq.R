## 42_corporate_hq.R
## Opt-in add-on block "corporate" for the lean multiverse (decided 2026-11-28;
## notes/corporate-hq-measures.md parts D-H). Corporate-HQ density is a sensitivity
## test, not a core covariate. With the 13 covariates it adds dR2 <= .01 for counts and
## nothing within metros, and foundation wealth, need, heterogeneity and education
## absorb it. Like the lag block of runs v6/v7, it has no default: each alternative ADDS
## one HQ measure to the full default model, in every arm including within (the measures
## vary over time).
##   corporate:cbp100   CBP 551114 managing offices with 100+ employees (default measure of the block)
##   corporate:large    large-accelerated-filer public-company HQs (EDGAR; 2011+)
##   corporate:float    public float of HQ firms (SEC XBRL; 2012+)
## All three are counts or dollar totals (type B), so they take the spec's predictor form
## (raw, per capita, flog(x, pop), or its SAMI).
## Coverage: large starts in 2011 and float in 2012, so their within and within_long
## specs use 2011/2012-2022 (complete cases); the cs 2019 and pooled 2015-2022 specs are complete.
## Source AFTER 40_multiverse.R with MV_MODEL = "lean". It changes BLOCKS and COVS only in
## that R process. mv_grid() appends add-on specs after the base grid, so v11 spec_ids
## are unchanged.
## Since npdensity 0.3.0 the block is defined in the package (mv_optional_blocks()); this file
## takes it from mv_spec_config( "lean", addons = "corporate" ) and sets the globals 40 reads.

stopifnot( exists( "BLOCKS" ), MV_MODEL == "lean" )
local( {
  cfg <- mv_spec_config( "lean", addons = "corporate" )
  assign( "BLOCKS", cfg$blocks, globalenv() ); assign( "COVS", cfg$covs, globalenv() )
} )
HQ_ALTS <- BLOCKS$corporate$alt
HQ_OPS <- paste0( "corporate:", names( HQ_ALTS ) )
