## env/stage_v1.2.R
## Stages the v1.2-data frames for env/release_slices.R (2026-11-29). v1.2-data is v1.1-data plus:
##   - the three public-float columns of step 28 part A6 (hq_float, hq_float_n, hq_float_pc), joined
##     by key from the build that has them (MV_BUILD); every v1.1 column is kept byte for byte;
##   - the subsector frame of step 06b (subsector_cbsa_year: cbsa x year x NCCS group, filers and
##     spending), built from the 2026-11-18 clean-room NPO tables, whose human-services series is
##     identical to v1.1's n_filer_c3_hs / exp_c3_hs.
## The v1.1 columns come from the released slices in data/, not from MV_BUILD: the live build's
## NPO outcome table predates the 2026-11-17 NTEE fix, so its *_hs and *_nohu series differ from
## v1.1 in a few cells (<= 22 CBSA-years a year, <= .1% of totals).
##   Rscript env/stage_v1.2.R <stage_dir> [subsector_parquet]
## then: Rscript env/release_slices.R <stage_dir>

suppressPackageStartupMessages( { library( data.table ); library( arrow ) } )
a <- commandArgs( TRUE )
STAGE <- a[1]; stopifnot( !is.na( STAGE ) )
SUB <- if ( length( a ) >= 2 ) a[2] else "D:/MV_CLEAN/build/data/analysis/subsector_cbsa_year.parquet"
BUILD <- Sys.getenv( "MV_BUILD" )
NEW <- c( "hq_float", "hq_float_n", "hq_float_pc" )
KEYS <- list( cbsa_year = c( "cbsa", "year" ), county_year = c( "geoid", "year" ) )
od <- file.path( STAGE, "data", "analysis" ); dir.create( od, recursive = TRUE, showWarnings = FALSE )

for ( t in names( KEYS ) ) {
  k <- KEYS[[ t ]]
  rel <- rbindlist( lapply( sort( list.files( file.path( "data", t ), full.names = TRUE ) ), read_parquet ) )
  fr <- fread( "data/FRAMES.csv" )[ frame == t ]
  stopifnot( nrow( rel ) == fr$rows, ncol( rel ) == fr$cols, !any( NEW %in% names( rel ) ) )
  live <- as.data.table( read_parquet( file.path( BUILD, "data", "analysis", paste0( t, ".parquet" ) ) ) )[ , c( k, NEW ), with = FALSE ]
  stopifnot( uniqueN( live, by = k ) == nrow( live ), nrow( live ) == nrow( rel ) )
  n0 <- names( rel )
  rel <- merge( rel, live, by = k, all.x = TRUE, sort = FALSE )
  stopifnot( nrow( rel ) == fr$rows )
  setcolorder( rel, c( n0, NEW ) ); setorderv( rel, k )
  write_parquet( rel, file.path( od, paste0( t, ".parquet" ) ) )
  cat( sprintf( "%s: %d x %d (v1.1 %d cols + %d)\n", t, nrow( rel ), ncol( rel ), length( n0 ), length( NEW ) ) )
}
sub <- as.data.table( read_parquet( SUB ) )
setorder( sub, cbsa, year, grp )
write_parquet( sub, file.path( od, "subsector_cbsa_year.parquet" ) )
cat( sprintf( "subsector_cbsa_year: %d rows, %d CBSAs, %s\n", nrow( sub ), uniqueN( sub$cbsa ), paste( range( sub$year ), collapse = "-" ) ) )

## the subsector human-services rows reproduce the v1.1 frame's series
cb <- as.data.table( read_parquet( file.path( od, "cbsa_year.parquet" ), col_select = c( "cbsa", "year", "n_filer_c3", "n_filer_c3_hs" ) ) )
s <- sub[ , .( all = sum( n_filer_c3 ), hs = sum( n_filer_c3[ grp == "HMS" ] ) ), by = .( cbsa, year ) ]
m <- merge( cb, s, by = c( "cbsa", "year" ), all.x = TRUE )[ is.na( all ), `:=`( all = 0L, hs = 0L ) ]
cat( "cells where subsector totals differ from the frame: all", m[ !is.na( n_filer_c3 ) & all != n_filer_c3, .N ],
     " human services", m[ !is.na( n_filer_c3_hs ) & hs != n_filer_c3_hs, .N ], "\n" )
