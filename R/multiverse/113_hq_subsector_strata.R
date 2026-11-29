## 113_hq_subsector_strata.R
## Two additions to run v11 (MV_MODEL = lean), run together because they share the engine:
##   1. corporate-HQ add-on block (R/lib/42_corporate_hq.R): every add-on spec of the principled
##      grid, i.e. the default model + one HQ measure (cbp100 / large / float), drop none, all forks,
##      all 11 v11 outcomes. Compared with the matched v11 default spec (same fork settings).
##   2. subsector strata (D11 / O2 decision, notes/subsector-fork-results.md): human services
##      (n_filer_c3_hs, exp_c3_hs: NTEE I-P, already in the panel) and health excluding hospitals
##      (NTEE E-H minus hospital codes; from the R/notes/108 part 1 subsector file, same rules as
##      06_npo_assemble.R). The full principled grid of the filer (n_filer_c3) and spending (exp_c3)
##      outcomes, every op, drop and the HQ add-on, with the outcome swapped. Compared with the
##      full sector in the same specs.
## spec_id: add-on specs keep their grid ids (> 432,432); strata specs are 5e7 + row.
##   Rscript R/multiverse/113_hq_subsector_strata.R test              60 specs, timing
##   Rscript R/multiverse/113_hq_subsector_strata.R run [workers]     resumable batches -> data/spec/run_principled_hq_strata/
##   Rscript R/multiverse/113_hq_subsector_strata.R summary           tables -> same folder, summary_*.csv
## MV_V11_DIR: the v11 run (default D:/MV_CLEAN/build/data/spec/run_principled_v11)
## Subsector outcomes: the subsector frame in data/subsector_cbsa_year/ (data release v1.2-data, build
##   step 06b), or a long file in MV_SUBSECTOR_FILE (e.g. the 108 part 1 output the 2026-11-28 runs read,
##   identical for 2000-2022). Strata grid and columns: npdensity mv_strata_grid() / mv_add_subsectors().
## MV_STRATA_SET: "core" (default; HQ add-on + human services + health, run_principled_hq_strata/) or
##   "extra" (strata only: arts, religion-related, education excl. universities, universities, hospitals,
##   environment, public & societal benefit -> run_principled_strata_extra/, spec_id 6e7 + row; the
##   full-sector HQ add-on specs it compares with are read from the core run).

Sys.setenv( MV_MODEL = "lean" )
source( "R/lib/00_setup.R" )
source( "R/lib/40_multiverse.R" )
source( "R/lib/42_corporate_hq.R" )
suppressPackageStartupMessages( { library( parallel ); library( arrow ) } )
options( width = 230 )

args <- commandArgs( TRUE )
MODE <- if ( length( args ) ) args[1] else "run"
WORKERS <- if ( MODE == "run" && length( args ) >= 2 ) as.integer( args[2] ) else max( 1L, min( 14L, detectCores() - 2L ) )
BATCH <- 1000L
SET <- Sys.getenv( "MV_STRATA_SET", "core" ); stopifnot( SET %in% c( "core", "extra" ) )
CORE_DIR <- file.path( OUT$spec, "run_principled_hq_strata" )
RUN_DIR <- if ( SET == "core" ) CORE_DIR else file.path( OUT$spec, "run_principled_strata_extra" )
BAT <- file.path( RUN_DIR, "batches" )
dir.create( BAT, recursive = TRUE, showWarnings = FALSE )
V11 <- Sys.getenv( "MV_V11_DIR", "D:/MV_CLEAN/build/data/spec/run_principled_v11" )
F_SUB <- Sys.getenv( "MV_SUBSECTOR_FILE", "" )                 # "" = the released subsector frame in data/
KEYS <- c( "construct", "hu", "ident", "dv_form", "pred_form", "rhs_logP", "unit", "est", "cs_year", "outlier" )
GRP_LAB <- c( hs = "human services", hel = "health (excl. hospitals)", art = "arts", rel = "religion-related",
              edu = "education (excl. universities)", uni = "universities", hos = "hospitals", env = "environment",
              psb = "public & societal benefit" )
GROUPS <- if ( SET == "core" ) c( "HMS", "HEL" ) else c( "ART", "REL", "EDU", "UNI", "HOS", "ENV", "PSB" )
SFX <- mv_subsectors()[ match( GROUPS, grp ), suffix ]
STRATA <- setNames( c( paste0( "n_filer_c3_", SFX ), paste0( "exp_c3_", SFX ) ), rep( c( "n_filer_c3", "exp_c3" ), each = length( SFX ) ) )

## ---- specification set ----------------------------------------------------------------
## strata: npdensity::mv_strata_grid() (0.3.0), filer then spending, groups in GROUPS order
grid <- build_grid( "principled" )[ is.na( dup_of ) ]
base_n <- grid[ !op %in% HQ_OPS, .N ]
stopifnot( base_n == 432432L )                                  # v11 grid unchanged
hq <- if ( SET == "core" ) grid[ op %in% HQ_OPS ][ , set := "hq_addon" ] else grid[ 0 ]
st <- mv_strata_grid( grid, GROUPS, id_offset = if ( SET == "core" ) 5e7 else 6e7 )[ , set := "stratum" ][ , stratum := NULL ]
specs <- rbind( hq, st, fill = TRUE )
specs[ , batch := ( seq_len( .N ) - 1L ) %/% BATCH + 1L ]
log_msg( "HQ add-on specs: ", format( nrow( hq ), big.mark = "," ), "; strata specs: ", format( nrow( st ), big.mark = "," ),
         "; batches: ", max( specs$batch ) )

## ---- panel with the subsector outcome columns ------------------------------------------------
## The subsector frame of data release v1.2-data (build step 06b; data/subsector_cbsa_year/), or
## MV_SUBSECTOR_FILE. It reproduces the 108 part 1 file used for the runs of 2026-11-28 exactly for
## 2000-2022 and adds 2023-24, which no specification reads. mv_add_subsectors() keeps the panel's
## own n_filer_c3_hs / exp_c3_hs for human services, as the runs did.
strata_panel <- function() {
  P <- load_panel()
  sub <- if ( nzchar( F_SUB ) ) {
    s <- fread( F_SUB, colClasses = list( character = "cbsa" ) )
    if ( "n" %in% names( s ) ) setnames( s, c( "n", "exp" ), c( "n_filer_c3", "exp_c3" ) )
    s
  } else mv_read_frame( "subsector_cbsa_year", dir = "data" )
  P <- mv_add_subsectors( P, sub, GROUPS )
  hs <- merge( sub[ grp == "HMS", .( hms = sum( n_filer_c3 ) ), keyby = year ],
               P[ , .( panel = sum( n_filer_c3_hs, na.rm = TRUE ) ), keyby = year ], by = "year" )[ year %in% 2000:2022 ]
  stopifnot( all( abs( hs$hms / hs$panel - 1 ) < .01 ) )        # subsector frame agrees with the panel
  P
}

run_set <- function( g, P ) rbindlist( lapply( seq_len( nrow( g ) ), function( i ) {
  r <- tryCatch( run_spec( g[ i ], P ), error = function( e ) NULL ); r } ) )

if ( MODE == "test" ) {
  P <- strata_panel()
  set.seed( 3 ); t <- specs[ sample( .N, 60 ) ]
  tm <- system.time( r <- run_set( t, P ) )
  log_msg( "60 specs in ", round( tm[ 3 ], 1 ), " s; fitted ", uniqueN( r$spec_id ) )
  print( r[ term %in% unlist( HQ_ALTS ) ][ 1:10 ] )
}

if ( MODE == "run" ) {
  write_parquet( specs, file.path( RUN_DIR, "specs.parquet" ) )
  done <- as.integer( sub( "^coefs_(\\d+)\\.parquet$", "\\1", list.files( BAT, pattern = "^coefs_\\d+\\.parquet$" ) ) )
  todo <- setdiff( seq_len( max( specs$batch ) ), done )
  log_msg( length( todo ), " batches to run on ", WORKERS, " workers" )
  P <- strata_panel()
  cl <- makePSOCKcluster( WORKERS ); on.exit( try( stopCluster( cl ), silent = TRUE ), add = TRUE )
  clusterEvalQ( cl, { Sys.setenv( MV_MODEL = "lean" ); source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" )
                      source( "R/lib/42_corporate_hq.R" ); library( arrow ); NULL } )
  clusterExport( cl, c( "specs", "P", "BAT", "run_set" ), envir = environment() )
  t0 <- Sys.time()
  invisible( parLapplyLB( cl, todo, function( b ) {
    g <- specs[ batch == b ]; r <- run_set( g, P )
    write_parquet( data.table( spec_id = g$spec_id, ok = g$spec_id %in% r$spec_id ), file.path( BAT, sprintf( "status_%04d.parquet", b ) ) )
    write_parquet( r, file.path( BAT, sprintf( "coefs_%04d.parquet", b ) ) ); b } ) )
  log_msg( "run finished in ", round( difftime( Sys.time(), t0, units = "mins" ), 1 ), " min" )
}

if ( MODE == "summary" ) {
  specs <- as.data.table( read_parquet( file.path( RUN_DIR, "specs.parquet" ) ) )
  res <- rbindlist( lapply( list.files( BAT, pattern = "^coefs_", full.names = TRUE ), read_parquet ) )
  stt <- rbindlist( lapply( list.files( BAT, pattern = "^status_", full.names = TRUE ), read_parquet ) )
  log_msg( "fitted ", sum( stt$ok ), " of ", nrow( stt ), " specs" )
  ny <- c( cs = 1, pooled = 8, within = 13, within_long = 23 )
  add_pr <- function( r, s ) {
    r <- merge( r, s[ , .( spec_id, ident ) ], by = "spec_id" )
    r[ , k := .N, by = spec_id ][ , df := pmax( round( n / ny[ ident ] ) - k - 1, 5 ) ][ , pr := stat / sqrt( stat^2 + df ) ]
    r[ , c( "ident", "k", "df" ) := NULL ][] }
  res <- add_pr( res, specs )
  v11s <- as.data.table( read_parquet( file.path( V11, "specs.parquet" ) ) )[ op == "default" & drop == "none" | outcome %in% names( STRATA ) ]
  v11c <- as.data.table( read_parquet( file.path( V11, "coefs.parquet" ) ) )[ spec_id %in% v11s$spec_id ]
  v11c <- add_pr( v11c, v11s )
  r2 <- function( d ) d[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, 2 ) else z ) ]

  ## ---- 1. HQ add-on vs the v11 default twin (core set; the extra set reads the add-on fits from it) ----
  if ( SET == "core" ) {
    h <- merge( res, specs[ set == "hq_addon", c( "spec_id", "outcome", "op", "drop", KEYS ), with = FALSE ], by = "spec_id" )
  } else {
    cs <- as.data.table( read_parquet( file.path( CORE_DIR, "specs.parquet" ) ) )[ set == "hq_addon" & outcome %in% names( STRATA ) ]
    cr <- rbindlist( lapply( list.files( file.path( CORE_DIR, "batches" ), pattern = "^coefs_", full.names = TRUE ), read_parquet ) )[ spec_id %in% cs$spec_id ]
    h <- merge( add_pr( cr, cs ), cs[ , c( "spec_id", "outcome", "op", "drop", KEYS ), with = FALSE ], by = "spec_id" )
  }
  if ( SET == "core" ) {
  tw <- merge( v11c, v11s[ op == "default" & drop == "none", c( "spec_id", "outcome", KEYS ), with = FALSE ], by = "spec_id" )
  hq_term <- h[ term %in% unlist( HQ_ALTS ), .( med_pr = median( pr ), share_sig = mean( p < .05 ), specs = .N ),
                by = .( op, construct, ident ) ]
  fwrite( hq_term, file.path( RUN_DIR, "summary_hq_term.csv" ) )
  cat( "\n== HQ term: median partial r, share p < .05 ==\n" )
  print( r2( dcast( hq_term, op + construct ~ ident, value.var = c( "med_pr", "share_sig" ) ) ) )
  m <- merge( h[ !term %in% c( unlist( HQ_ALTS ), "logP" ), c( "term", "pr", "p", "outcome", "op", KEYS ), with = FALSE ],
              tw[ term != "logP", c( "term", "pr", "p", "outcome", KEYS ), with = FALSE ], by = c( "term", "outcome", KEYS ), suffixes = c( "_hq", "_v11" ) )
  sh <- m[ , .( pairs = .N, mean_abs_move = mean( abs( pr_hq - pr_v11 ) ), p95_move = quantile( abs( pr_hq - pr_v11 ), .95 ),
                sign_flip = mean( sign( pr_hq ) != sign( pr_v11 ) ), sig_change = mean( ( p_hq < .05 ) != ( p_v11 < .05 ) ) ),
           by = .( op, ident, term ) ]
  fwrite( sh, file.path( RUN_DIR, "summary_hq_shift.csv" ) )
  cat( "\n== lean terms, HQ add-on vs v11 twin: mean |change in partial r| by op x ident (max over terms) ==\n" )
  print( r2( sh[ , .( mean_move = mean( mean_abs_move ), worst_term = term[ which.max( mean_abs_move ) ], worst = max( mean_abs_move ),
                      sign_flip = mean( sign_flip ), sig_change = mean( sig_change ) ), by = .( op, ident ) ][ order( op, ident ) ] ) )
  }

  ## ---- 2. strata vs the full sector --------------------------------------------------------------
  s <- merge( res, specs[ set == "stratum", c( "spec_id", "outcome", "base_outcome", "op", "drop", KEYS ), with = FALSE ], by = "spec_id" )
  s[ , stratum := GRP_LAB[ sub( "^(n_filer_c3|exp_c3)_", "", outcome ) ] ]
  full <- merge( v11c, v11s[ outcome %in% names( STRATA ), c( "spec_id", "outcome", "op", "drop", KEYS ), with = FALSE ], by = "spec_id" )
  ## full-sector HQ add-on specs come from this run
  full <- rbind( full, h[ outcome %in% names( STRATA ), names( full ), with = FALSE ] )
  full[ , stratum := "full sector" ]; setnames( full, "outcome", "base_outcome" )
  A <- rbind( s[ , c( "stratum", "base_outcome", "op", "drop", KEYS, "term", "pr", "p" ), with = FALSE ],
              full[ , c( "stratum", "base_outcome", "op", "drop", KEYS, "term", "pr", "p" ), with = FALSE ] )
  A[ , construct := fifelse( base_outcome == "n_filer_c3", "filers", "spending" ) ]
  A[ term %in% unlist( HQ_ALTS ), term := "corporate HQ (add-on)" ]
  S <- A[ term != "logP", .( med_pr = median( pr ), q25 = quantile( pr, .25 ), q75 = quantile( pr, .75 ),
                             share_sig = mean( p < .05 ), share_pos = mean( pr > 0 ), specs = .N ), by = .( stratum, construct, ident, term ) ]
  fwrite( S, file.path( RUN_DIR, "summary_strata.csv" ) )
  for ( cn in c( "filers", "spending" ) ) for ( id in c( "within", "cs", "pooled" ) ) {
    cat( "\n== strata:", cn, id, "| median partial r [share p < .05] ==\n" )
    x <- S[ construct == cn & ident == id ][ , cell := sprintf( "%5.2f [%.2f]", med_pr, share_sig ) ]
    print( dcast( x, term ~ factor( stratum, c( "full sector", GRP_LAB[ SFX ] ) ), value.var = "cell" ) ) }
  ## matched agreement: stratum vs full sector in the same spec
  mm <- merge( A[ stratum != "full sector" ], A[ stratum == "full sector", c( "base_outcome", "op", "drop", KEYS, "term", "pr", "p" ), with = FALSE ],
               by = c( "base_outcome", "op", "drop", KEYS, "term" ), suffixes = c( "", "_full" ) )
  ag <- mm[ term != "logP", .( same_sign = mean( sign( pr ) == sign( pr_full ) ), cor = cor( pr, pr_full ), mean_abs_diff = mean( abs( pr - pr_full ) ) ),
            by = .( stratum, construct, ident ) ]
  fwrite( ag, file.path( RUN_DIR, "summary_strata_agreement.csv" ) )
  cat( "\n== strata vs full sector in the same specification ==\n" ); print( r2( ag[ order( construct, ident, stratum ) ] ) )
}
