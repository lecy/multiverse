## 108_subsector_fork.R
## Subsector fork test (O2 in the Data Construction Plan; D11 card). D11 fitted separate Poisson
## models for each NCCS subsector, but only in the 2022 cross-section (e-file subsector file from
## 50_followups_jeremy.R part 3). The paper now leads with within-metro estimates, so this script
## asks whether the subsector split matters there too.
##
##   Part 1  build: metro/CBSA x year x 11 NCCS subsectors (unknown "UNU" dropped), active c3 filer
##           counts and spending, 2000-2022, with 06_npo_assemble.R's rules: CORE <= 2010, SOI
##           2011-2019, e-file 2020+; EIN location by nearest BMF snapshot; invalid NTEE codes
##           resolved with resolve_ntee(); $50k real floor; spending in 2022 $.
##   Part 2  check: the human-services and all-group totals against n_filer_c3_hs / exp_c3_hs and
##           n_filer_c3 / exp_c3 in the analysis panel.
##   Part 3  fork: the default-model, drop-none specifications of run v11 (MV_MODEL = lean) for
##           filers and spending, refitted with each subsector as the outcome, for the cross-section,
##           pooled, within (2010-2022) and within_long (2000-2022) arms. The engine is unchanged
##           (mv_run_spec); only the outcome column is swapped.
##   Part 4  summary: median partial r by subsector x arm x term, sign agreement with the 11-group
##           total, share significant, and the subsector variance split (between vs within metros).
##
##
## 2026-11-29: part 1 is now build step 06b (R/build/C_npo_panel/06b_npo_subsector.R), which writes
## the subsector frame released in v1.2-data (data/subsector_cbsa_year/); it reproduces p11 exactly
## for 2000-2022. Part 1 here is kept as the record of the first run.
## Outputs: BUILD/data/followup/p11_*  (BUILD = D:/MV_CLEAN/build on this machine)
## Run from multiverse/:
##   $env:MV_BUILD = "D:/MV_CLEAN/build"; $env:MV_MODEL = "lean"
##   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" R/notes/108_subsector_fork.R [parts] > D:/MV_CLEAN/build/logs/108.log 2>&1

Sys.setenv( MV_MODEL = "lean" )
source( "R/lib/00_setup.R" )
source( "R/lib/40_multiverse.R" )
suppressPackageStartupMessages( { library( arrow ); library( parallel ) } )
options( width = 250 )
FU <- file.path( BUILD, "data", "followup" ); dir.create( FU, recursive = TRUE, showWarnings = FALSE )
PARTS <- if ( length( commandArgs( TRUE ) ) ) as.integer( commandArgs( TRUE ) ) else 1:4

GRP <- c( ART = "Arts", EDU = "Education", ENV = "Environment/animals", HEL = "Health", HMS = "Human services",
          IFA = "International", PSB = "Public/societal benefit", REL = "Religion-related", MMB = "Mutual/membership",
          HOS = "Hospitals", UNI = "Universities" )
f_sub <- file.path( FU, "p11_subsector_cbsa_year.csv" )

## ===========================================================================
## Part 1: build
## ===========================================================================
if ( 1 %in% PARTS ) {
  log_msg( "Part 1: subsector panel 2000-2022" )
  rd <- function( f ) as.data.table( read_parquet( file.path( OUT$npo, f ) ) )
  pce <- fread( file.path( OUT$diag, "pce_deflator.csv" ) )
  core <- rd( "orgyear_core.parquet" )[ year %in% 2000:2010 & subsec_group == "c3" ]
  soi  <- rd( "orgyear_soi.parquet" )[ year %in% 2011:2023 ]
  ef   <- rd( "orgyear_efile.parquet" )[ year %in% 2020:2024 ]
  ## locate_ein(), as in 06_npo_assemble.R
  loc <- fread( file.path( OUT$npo, "ein_location_bmf.csv.gz" ),
                colClasses = list( character = c( "EIN", "geoid", "ntee3", "subsec", "zip5" ) ) )
  loc <- loc[ !is.na( geoid ), .( ein = EIN, year_bmf = year, geoid_bmf = geoid, ntee3_bmf = ntee3 ) ]
  setkey( loc, ein, year_bmf )
  cur <- unique( rbind( soi[ !is.na( geoid ), .( ein, geoid, ntee3, year ) ],
                        ef[  !is.na( geoid ), .( ein, geoid, ntee3, year ) ] )[ order( ein, -year ) ],
                 by = "ein" )[ , .( ein, geoid_cur = geoid, ntee3_cur = ntee3 ) ]
  locate_ein <- function( d ) {
    d <- copy( d )[ , rowid := .I ]
    j <- loc[ d[ , .( ein, year_bmf = year, rowid ) ], on = .( ein, year_bmf ), roll = "nearest" ]
    d[ j, on = "rowid", `:=`( geoid_bmf = i.geoid_bmf, ntee3_bmf = i.ntee3_bmf ) ]
    d <- merge( d, cur, by = "ein", all.x = TRUE )
    d[ , geoid := fifelse( !is.na( geoid_bmf ), geoid_bmf, geoid_cur ) ]
    d[ , ntee3 := fcoalesce( fifelse( ntee3_bmf == "", NA_character_, ntee3_bmf ),
                             fifelse( ntee3 == "", NA_character_, toupper( substr( ntee3, 1, 3 ) ) ),
                             ntee3_cur ) ]
    d
  }
  core <- locate_ein( core )
  keep <- c( "ein", "year", "rev", "exp", "ntee3", "ind", "geoid" )
  stack <- list( core[ year <= 2010 ], soi[ year %in% 2011:2019 & subsec_group == "c3" ],
                 ef[ year %in% 2020:2022 & subsec_group == "c3" ] )
  for ( d in stack ) for ( v in setdiff( keep, names( d ) ) ) d[ , ( v ) := NA ]
  org <- rbindlist( lapply( stack, function( d ) d[ , ..keep ] ) )[ !is.na( geoid ) ]
  rm( core, soi, ef, stack, loc, cur ); gc()
  org[ , ntee3 := toupper( ntee3 ) ]
  st <- resolve_ntee( org, "ein", "ntee3" ); rm( st )
  org <- merge( org, pce[ , .( year, to2022, floor_nom ) ], by = "year" )
  org <- org[ !is.na( pmax( rev, exp, na.rm = TRUE ) ) & pmax( rev, exp, na.rm = TRUE ) >= floor_nom ]
  map_ntee <- function( n ) { a <- substr( n, 1, 1 )
    fcase( n %in% NTEE_UNIV, "UNI", n %in% NTEE_HOSP, "HOS", a == "A", "ART", a == "B", "EDU",
           a %in% c( "C", "D" ), "ENV", a %in% c( "E", "F", "G", "H" ), "HEL", a %in% LETTERS[ 9:16 ], "HMS",
           a == "Q", "IFA", a %in% LETTERS[ 18:23 ], "PSB", a == "X", "REL", a == "Y", "MMB", default = "UNU" ) }
  ## NTEE code first (same basis as the panel's *_hs columns); the e-file industry code only
  ## where the NTEE code is missing
  org[ , grp := map_ntee( ntee3 ) ]
  org[ grp == "UNU" & !is.na( ind ) & ind %in% names( GRP ), grp := ind ]
  org[ grp == "UNU" & ( ntee3 %in% c( NTEE_HOSP, NTEE_UNIV ) ), grp := fifelse( ntee3 %in% NTEE_HOSP, "HOS", "UNI" ) ]
  cov <- org[ , .( n = .N, unknown = mean( grp == "UNU" ) ), keyby = year ]
  print( cov ); fwrite( cov, file.path( FU, "p11_unknown_share.csv" ) )
  sp <- fread( file.path( OUT$geo, "county_spine.csv" ), colClasses = list( character = c( "geoid", "cbsa" ) ) )
  org <- merge( org, sp[ !is.na( cbsa ) & cbsa != "", .( geoid, cbsa ) ], by = "geoid" )
  sub <- org[ , .( n = .N, exp = sum( pmax( exp, 0, na.rm = TRUE ) * to2022 ) ), by = .( cbsa, year, grp ) ]
  fwrite( sub, f_sub )
  log_msg( "wrote ", f_sub, ": ", nrow( sub ), " rows" )
}

## ---- panel with subsector outcome columns --------------------------------------
sub_panel <- function() {
  P <- load_panel()
  sub <- fread( f_sub, colClasses = list( character = "cbsa" ) )
  w <- dcast( sub[ grp != "UNU" ], cbsa + year ~ grp, value.var = c( "n", "exp" ), fill = 0 )
  for ( g in names( GRP ) ) for ( v in c( "n", "exp" ) ) if ( !paste0( v, "_", g ) %in% names( w ) ) w[ , ( paste0( v, "_", g ) ) := 0 ]
  w[ , n_ALL := rowSums( .SD ), .SDcols = paste0( "n_", names( GRP ) ) ]
  w[ , exp_ALL := rowSums( .SD ), .SDcols = paste0( "exp_", names( GRP ) ) ]
  setnames( w, setdiff( names( w ), c( "cbsa", "year" ) ), paste0( "sub_", setdiff( names( w ), c( "cbsa", "year" ) ) ) )
  P <- merge( P, w, by = c( "cbsa", "year" ), all.x = TRUE )
  sc <- grep( "^sub_", names( P ), value = TRUE )
  P[ year %in% 2000:2022, ( sc ) := lapply( .SD, function( z ) fifelse( is.na( z ), 0, z ) ), .SDcols = sc ]
  P
}

## ===========================================================================
## Part 2: check against the panel
## ===========================================================================
if ( 2 %in% PARTS ) {
  log_msg( "Part 2: check" )
  P <- sub_panel()
  ck <- P[ year %in% 2000:2022, .( n_filer_c3 = sum( n_filer_c3, na.rm = TRUE ), sub_all = sum( sub_n_ALL ),
                                    n_hs = sum( n_filer_c3_hs, na.rm = TRUE ), sub_hs = sum( sub_n_HMS ),
                                    exp_c3 = sum( exp_c3, na.rm = TRUE ) / 1e9, sub_exp_all = sum( sub_exp_ALL ) / 1e9,
                                    exp_hs = sum( exp_c3_hs, na.rm = TRUE ) / 1e9, sub_exp_hs = sum( sub_exp_HMS ) / 1e9 ), keyby = year ]
  ck[ , `:=`( r_all = sub_all / n_filer_c3, r_hs = sub_hs / n_hs, r_exp_all = sub_exp_all / exp_c3, r_exp_hs = sub_exp_hs / exp_hs ) ]
  print( ck[ , lapply( .SD, function( z ) round( z, 3 ) ) ] ); fwrite( ck, file.path( FU, "p11_check_totals.csv" ) )
  m <- P[ year %in% 2000:2022 & cbsa_type == "metro" & n_filer_c3_hs > 0 ]
  cat( "metro-year log correlation, HS counts (panel vs rebuilt):", round( cor( log( m$n_filer_c3_hs ), log( pmax( m$sub_n_HMS, .5 ) ) ), 4 ), "\n" )
  ## between/within variance of log density by subsector, metros 2010-2022 (positive counts)
  vs <- rbindlist( lapply( c( "ALL", names( GRP ) ), function( g ) {
    z <- P[ year %in% 2010:2022 & cbsa_type == "metro", .( cbsa, year, y = log( get( paste0( "sub_n_", g ) ) / population ) ) ][ is.finite( y ) ]
    z[ , yd := y - mean( y ), by = year ]
    tot <- var( z$yd ); within <- var( z$yd - ave( z$yd, z$cbsa ) )
    data.table( grp = g, metro_years = nrow( z ), zero_share = 1 - nrow( z ) / P[ year %in% 2010:2022 & cbsa_type == "metro", .N ],
                within_share = within / tot,
                ## year-to-year noise: SD of first differences of log density
                sd_dlog = z[ order( cbsa, year ), sd( diff( y ) ), by = cbsa ][ , median( V1, na.rm = TRUE ) ] ) } ) )
  print( vs[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, 3 ) else z ) ] )
  fwrite( vs, file.path( FU, "p11_variance_split.csv" ) )
}

## ===========================================================================
## Part 3: fork
## ===========================================================================
if ( 3 %in% PARTS ) {
  log_msg( "Part 3: subsector fork" )
  g <- build_grid( "principled" )[ is.na( dup_of ) & op == "default" & drop == "none" & outcome %in% c( "n_filer_c3", "exp_c3" ) ]
  base <- copy( g )[ , ident := as.character( ident ) ]
  wl <- copy( g[ ident == "within" ] )[ , ident := "within_long" ]
  base <- rbind( base, wl )
  print( base[ , .N, by = .( ident, outcome ) ] )
  outs <- c( "ALL", names( GRP ) )
  specs <- rbindlist( lapply( outs, function( s ) copy( base )[ , `:=`( grp = s,
             outcome = fifelse( outcome == "n_filer_c3", paste0( "sub_n_", s ), paste0( "sub_exp_", s ) ) ) ] ) )
  specs[ , spec_id := .I ]
  log_msg( "specifications: ", nrow( specs ) )
  P <- sub_panel()
  W <- max( 1L, min( 14L, detectCores() - 2L ) )
  chunks <- split( seq_len( nrow( specs ) ), cut( seq_len( nrow( specs ) ), W * 4, labels = FALSE ) )
  cl <- makePSOCKcluster( W ); on.exit( try( stopCluster( cl ), silent = TRUE ), add = TRUE )
  clusterEvalQ( cl, { Sys.setenv( MV_MODEL = "lean" ); source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" ); NULL } )
  clusterExport( cl, c( "specs", "P" ), envir = environment() )
  t0 <- Sys.time()
  res <- rbindlist( parLapply( cl, chunks, function( ix ) rbindlist( lapply( ix, function( i ) {
    r <- tryCatch( run_spec( specs[ i ], P ), error = function( e ) NULL ); r } ) ) ) )
  log_msg( "fitted in ", round( difftime( Sys.time(), t0, units = "mins" ), 1 ), " min; coefficient rows ", nrow( res ) )
  res <- merge( res, specs[ , .( spec_id, grp, ident, construct = fifelse( grepl( "^sub_n_", outcome ), "filers", "spending" ),
                                 dv_form, pred_form, unit, est, cs_year, outlier, rhs_logP ) ], by = "spec_id" )
  write_parquet( res, file.path( FU, "p11_fork_coefs.parquet" ) )
  write_parquet( specs, file.path( FU, "p11_fork_specs.parquet" ) )
}

## ===========================================================================
## Part 4: summary
## ===========================================================================
if ( 4 %in% PARTS ) {
  log_msg( "Part 4: summary" )
  res <- as.data.table( read_parquet( file.path( FU, "p11_fork_coefs.parquet" ) ) )
  specs <- as.data.table( read_parquet( file.path( FU, "p11_fork_specs.parquet" ) ) )
  ny <- c( cs = 1, pooled = 8, within = 13, within_long = 23 )
  k <- res[ , .( k = .N ), by = spec_id ]
  res <- merge( res, k, by = "spec_id" )
  res[ , df := pmax( round( n / ny[ ident ] ) - k - 1, 5 ) ]
  res[ , pr := stat / sqrt( stat^2 + df ) ]
  fit_rate <- specs[ , .( specs = .N ), by = .( grp, ident ) ][ res[ , .( fitted = uniqueN( spec_id ) ), by = .( grp, ident ) ], on = .( grp, ident ) ]
  print( dcast( fit_rate[ , .( grp, ident, rate = round( fitted / specs, 2 ) ) ], grp ~ ident, value.var = "rate" ) )
  x <- res[ term != "logP" ]
  ## agreement with the 11-group total in the same specification
  ref <- x[ grp == "ALL", .( key = paste( ident, construct, dv_form, pred_form, unit, est, cs_year, outlier, rhs_logP ), term, pr_all = pr, p_all = p ) ]
  x[ , key := paste( ident, construct, dv_form, pred_form, unit, est, cs_year, outlier, rhs_logP ) ]
  x <- merge( x, ref, by = c( "key", "term" ) )
  S <- x[ , .( med_pr = median( pr ), share_sig = mean( p < .05 ), same_sign = mean( sign( pr ) == sign( pr_all ) ),
               sig_opposite = mean( p < .05 & sign( pr ) != sign( pr_all ) ), specs = .N ), by = .( ident, construct, grp, term ) ]
  fwrite( S, file.path( FU, "p11_fork_summary.csv" ) )
  r2 <- function( d ) d[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, 2 ) else z ) ]
  for ( id in c( "cs", "within", "within_long" ) ) for ( cn in c( "filers", "spending" ) ) {
    cat( "\n== median partial r:", id, cn, "==\n" )
    w <- dcast( S[ ident == id & construct == cn ], term ~ factor( grp, c( "ALL", names( GRP ) ) ), value.var = "med_pr" )
    print( r2( w ) ) }
  ## per term: how many of 11 subsectors share the total's median sign, and how many have |median pr| >= .05 the other way
  A <- merge( S[ grp != "ALL" ], S[ grp == "ALL", .( ident, construct, term, all_pr = med_pr ) ], by = c( "ident", "construct", "term" ) )[
    , .( all_pr = all_pr[ 1 ], n_same = sum( sign( med_pr ) == sign( all_pr ) ), n_opp_05 = sum( sign( med_pr ) != sign( all_pr ) & abs( med_pr ) >= .05 ),
         range_lo = min( med_pr ), range_hi = max( med_pr ), hms = med_pr[ grp == "HMS" ] ), by = .( ident, construct, term ) ]
  fwrite( A, file.path( FU, "p11_fork_agreement.csv" ) )
  cat( "\n== agreement with the 11-group total (of 11 subsectors) ==\n" ); print( r2( A[ ident %in% c( "cs", "within" ) ][ order( construct, ident, term ) ] ), nrows = 200 )
  ## how far the subsector split moves results compared with the identification arm:
  ## mean |pr_sub - pr_all| within an arm vs mean |pr_within - pr_cs| for the total
  d_sub <- x[ grp != "ALL", .( mad_sub = mean( abs( pr - pr_all ) ) ), by = .( ident, construct ) ]
  print( r2( d_sub ) ); fwrite( d_sub, file.path( FU, "p11_fork_divergence.csv" ) )
}
