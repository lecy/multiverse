## 111_corporate_hq_subsector.R
## Does corporate-HQ density predict elite-oriented nonprofits ("Golfing Alone": Marquis, Davis &
## Glynn 2013) once the subsector is the outcome? 109 part D tested BMF registered counts in four
## groups and found nothing. This script uses the 990 filer counts and spending of the 11 NCCS
## subsectors (R/notes/108 part 1) and asks, for each subsector:
##   levels   Poisson PML of filers / spending with log P, cs 2022 / pooled 2011-2022 (year FE, log P
##            slope by year) / within (metro + year FE), for three models:
##              alone = log P + HQ          (the size-adjusted association)
##              full  = log P + lean + HQ   (does it survive the 13 covariates?)
##              lean  = log P + lean        (for the shift in lean terms and pseudo-R2)
##   growth   2012-2022 log growth, log((y22 + 1) / (y12 + 1)), on the 2012 HQ measure, the 2012 log
##            density, the 2012 lean covariates and log P (OLS, robust SEs); and with the 2012-22 change
##            in the HQ SAMI added (long difference).
## HQ measures (SAMI form, as in 107/110): CBP 551114 100+ establishments, large public HQs, public float.
## Common sample: metros with every lean covariate and HQ measure, 2011-2022 (2012-2022 for float).
##
## Run from multiverse/ (MV_BUILD from ~/Documents/.Renviron):
##   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" R/notes/111_corporate_hq_subsector.R > $env:MV_BUILD/logs/111.log 2>&1
## Input:  the subsector file of 108 part 1 (MV_SUBSECTOR_FILE; default D:/MV_CLEAN/build/data/followup/p11_subsector_cbsa_year.csv)
## Output: $MV_BUILD/data/diagnostics/corphq_sub_{levels,growth,summary}.csv

suppressWarnings( suppressPackageStartupMessages( {
  source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" ) } ) )
options( width = 230 )
DOUT <- file.path( BUILD, "data", "diagnostics" ); dir.create( DOUT, recursive = TRUE, showWarnings = FALSE )
F_SUB <- Sys.getenv( "MV_SUBSECTOR_FILE", "D:/MV_CLEAN/build/data/followup/p11_subsector_cbsa_year.csv" )
YRS <- 2011:2022; CS_YEAR <- 2022L

GRP <- c( ALL = "All 11 subsectors", ART = "Arts", EDU = "Education", UNI = "Universities", ENV = "Environment/animals",
          HEL = "Health", HOS = "Hospitals", HMS = "Human services", IFA = "International",
          PSB = "Public/societal benefit", REL = "Religion-related", MMB = "Mutual/membership" )
ELITE <- c( "ART", "EDU", "UNI" )      # Marquis et al.'s elite-oriented subsectors: arts, culture, education
LEAN <- c( "poverty_rate", "pct_65plus", "gini_m", "pct_nonwhite", "rel_frac", "age_sd",
           "s_pf_assets", "pct_ba", "turnout", "lag_g10", "s_gov_earn", "s_medicaid", "s_hist" )
FIXED <- "s_hist"
HQ <- c( h_cbp100 = "CBP 551114, 100+ employees", h_large = "Large public HQs (EDGAR)", h_float = "Public float of HQ firms" )
prt <- function( t, df ) t / sqrt( t^2 + df )

## ---- data -----------------------------------------------------------------------------------
p <- load_panel()[ cbsa_type == "metro" & year %in% 2011:2022 ]
sub <- fread( F_SUB, colClasses = list( character = "cbsa" ) )[ grp != "UNU" & year %in% 2011:2022 ]
w <- dcast( sub, cbsa + year ~ grp, value.var = c( "n", "exp" ), fill = 0 )
for ( g in setdiff( names( GRP ), "ALL" ) ) for ( v in c( "n", "exp" ) ) if ( !paste0( v, "_", g ) %in% names( w ) ) w[ , ( paste0( v, "_", g ) ) := 0 ]
w[ , n_ALL := rowSums( .SD ), .SDcols = paste0( "n_", setdiff( names( GRP ), "ALL" ) ) ]
w[ , exp_ALL := rowSums( .SD ), .SDcols = paste0( "exp_", setdiff( names( GRP ), "ALL" ) ) ]
p <- merge( p, w, by = c( "cbsa", "year" ), all.x = TRUE )
for ( v in grep( "^(n|exp)_[A-Z]{3}$", names( p ), value = TRUE ) ) set( p, i = which( is.na( p[[ v ]] ) ), j = v, value = 0 )
ck <- p[ , .( panel_hs = sum( n_filer_c3_hs, na.rm = TRUE ), sub_hs = sum( n_HMS ), panel_all = sum( n_filer_c3, na.rm = TRUE ), sub_all = sum( n_ALL ) ), keyby = year ]
print( ck[ , .( year, r_hs = round( sub_hs / panel_hs, 4 ), r_all = round( sub_all / panel_all, 4 ) ) ] )
stopifnot( all( abs( ck$sub_hs / ck$panel_hs - 1 ) < .01 ) )      # live panel and subsector file agree

sam_x <- function( x ) { ok <- is.finite( x ) & p$population > 0; z <- rep( NA_real_, length( x ) )
                         z[ ok ] <- flog( x[ ok ], p$population[ ok ] ); resid_logP( z, p$logP, p$year ) }
p[ , rel_frac := 1 - rel_hhi ]
p[ , `:=`( s_pf_assets = sam_x( pf_assets ), s_gov_earn = sam_x( gov_earn_sl ), s_medicaid = sam_x( tr_medicaid ),
           s_hist = sam_x( hist_pre1970 ), h_cbp100 = sam_x( cbp_hq_est100 ), h_large = sam_x( hq_pub_large ),
           h_float = sam_x( hq_float ) ) ]
YV <- c( paste0( "n_", names( GRP ) ), paste0( "exp_", names( GRP ) ) )
D <- p[ , c( "cbsa", "year", "logP", "population", YV, LEAN, names( HQ ) ), with = FALSE ]
need <- c( LEAN, "h_cbp100", "h_large" )
D <- D[ complete.cases( D[ , ..need ] ) ]
log_msg( "sample: ", nrow( D ), " metro-years, ", uniqueN( D$cbsa ), " metros" )

## ---- levels -------------------------------------------------------------------------------------
fit_pois <- function( dd, y, xs, ident ) {
  if ( ident == "within" ) xs <- setdiff( xs, FIXED )
  dd <- dd[ complete.cases( dd[ , c( y, xs ), with = FALSE ] ) ]
  for ( v in xs ) set( dd, j = v, value = dd[[ v ]] / sd( dd[[ v ]] ) )
  rhs <- paste( xs, collapse = " + " )
  f <- switch( ident, cs = paste( y, "~", rhs, "+ logP" ), pooled = paste( y, "~", rhs, "| year[logP]" ),
               within = paste( y, "~", rhs, "+ logP | cbsa + year" ) )
  r <- tryCatch( fepois( as.formula( f ), data = dd, vcov = if ( ident == "cs" ) "hetero" else ~cbsa ), error = function( e ) NULL )
  if ( is.null( r ) ) return( NULL )
  ct <- coeftable( r ); ct <- ct[ rownames( ct ) %in% xs, , drop = FALSE ]
  G <- uniqueN( dd$cbsa ); df <- G - length( xs ) - 2
  data.table( term = rownames( ct ), est = ct[ , 1 ], z = ct[ , 3 ], p = ct[ , 4 ], pr = prt( ct[ , 3 ], df ),
              metros = G, zeros = mean( dd[[ y ]] == 0 ), pr2 = tryCatch( as.numeric( r2( r, "pr2" ) ), error = function( e ) NA_real_ ) )
}
lev <- list()
for ( g in names( GRP ) ) for ( cn in c( "n", "exp" ) ) for ( id in c( "cs", "pooled", "within" ) ) {
  y <- paste0( cn, "_", g ); dd <- if ( id == "cs" ) D[ year == CS_YEAR ] else D
  b <- fit_pois( dd, y, LEAN, id )
  if ( !is.null( b ) ) lev[[ length( lev ) + 1 ]] <- b[ , `:=`( grp = g, construct = cn, ident = id, model = "lean", hq = NA_character_ ) ]
  for ( h in names( HQ ) ) {
    dh <- if ( h == "h_float" ) dd[ year >= 2012 ] else dd
    for ( m in c( "alone", "full" ) ) {
      r <- fit_pois( dh, y, if ( m == "alone" ) h else c( LEAN, h ), id )
      if ( !is.null( r ) ) lev[[ length( lev ) + 1 ]] <- r[ , `:=`( grp = g, construct = cn, ident = id, model = m, hq = h ) ] } } }
lev <- rbindlist( lev )
lev[ , construct := fifelse( construct == "n", "filers", "spending" ) ]
fwrite( lev, file.path( DOUT, "corphq_sub_levels.csv" ) )

## summary: HQ alone vs with the lean set, and the largest move in a lean term
hq_r <- lev[ model != "lean" & term == hq, .( grp, construct, ident, model, hq, pr, p ) ]
S <- dcast( hq_r, grp + construct + ident + hq ~ model, value.var = c( "pr", "p" ) )
mv <- merge( lev[ model == "full" & term %in% LEAN, .( grp, construct, ident, hq, term, pr ) ],
             lev[ model == "lean", .( grp, construct, ident, term, pr_lean = pr, pr2_lean = pr2 ) ], by = c( "grp", "construct", "ident", "term" ) )
mv <- mv[ , .( max_move = max( abs( pr - pr_lean ) ), most_moved = term[ which.max( abs( pr - pr_lean ) ) ] ), by = .( grp, construct, ident, hq ) ]
S <- merge( S, mv, by = c( "grp", "construct", "ident", "hq" ), all.x = TRUE )
d2 <- merge( unique( lev[ model == "full", .( grp, construct, ident, hq, pr2 ) ] ), unique( lev[ model == "lean", .( grp, construct, ident, pr2_lean = pr2 ) ] ),
             by = c( "grp", "construct", "ident" ) )[ , d_pr2 := pr2 - pr2_lean ]
S <- merge( S, d2[ , .( grp, construct, ident, hq, d_pr2 ) ], by = c( "grp", "construct", "ident", "hq" ), all.x = TRUE )
fwrite( S, file.path( DOUT, "corphq_sub_summary.csv" ) )
star <- function( r, p ) sprintf( "%5.2f%s", r, fifelse( p < .01, "**", fifelse( p < .05, "* ", "  " ) ) )
for ( cn in c( "filers", "spending" ) ) for ( h in names( HQ ) ) {
  cat( "\n==", cn, "|", HQ[[ h ]], "| partial r: alone -> with lean (cs / pooled / within) ==\n" )
  x <- S[ construct == cn & hq == h ][ , cell := paste( star( pr_alone, p_alone ), "->", star( pr_full, p_full ) ) ]
  w2 <- dcast( x, grp ~ factor( ident, c( "cs", "pooled", "within" ) ), value.var = "cell" )
  print( w2[ order( match( grp, names( GRP ) ) ) ] ) }
cat( "\n== largest move in a lean term's partial r, and delta pseudo-R2, CBP 100+ ==\n" )
print( S[ hq == "h_cbp100", .( grp, construct, ident, max_move = round( max_move, 2 ), most_moved, d_pr2 = round( d_pr2, 4 ) ) ][ order( construct, ident, match( grp, names( GRP ) ) ) ], nrows = 100 )

## ---- growth 2012-2022 ---------------------------------------------------------------------------
a <- D[ year == 2012 ]; z <- D[ year == 2022, c( "cbsa", YV, names( HQ ) ), with = FALSE ]
setnames( z, c( YV, names( HQ ) ), paste0( c( YV, names( HQ ) ), "_22" ) )
a <- merge( a, z, by = "cbsa" )
gr <- list()
for ( g in names( GRP ) ) for ( cn in c( "n", "exp" ) ) for ( h in names( HQ ) ) for ( ld in c( FALSE, TRUE ) ) {
  y <- paste0( cn, "_", g )
  dd <- copy( a )[ , `:=`( dy = log( ( get( paste0( y, "_22" ) ) + 1 ) / ( get( y ) + 1 ) ),
                           y0 = log( ( get( y ) + 1 ) / population ), dh = get( paste0( h, "_22" ) ) - get( h ) ) ]
  xs <- c( LEAN, "y0", h, if ( ld ) "dh" )
  dd <- dd[ complete.cases( dd[ , c( "dy", xs ), with = FALSE ] ) ]
  for ( x in xs ) set( dd, j = x, value = dd[[ x ]] / sd( dd[[ x ]] ) )
  r <- feols( as.formula( paste( "dy ~", paste( xs, collapse = " + " ), "+ logP" ) ), dd, vcov = "hetero" )
  ct <- coeftable( r ); df <- nobs( r ) - length( xs ) - 2; tm <- if ( ld ) "dh" else h
  gr[[ length( gr ) + 1 ]] <- data.table( grp = g, construct = fifelse( cn == "n", "filers", "spending" ), hq = h,
                                          version = fifelse( ld, "long difference (change in HQ)", "2012 level" ),
                                          pr = prt( ct[ tm, 3 ], df ), p = ct[ tm, 4 ], n = nobs( r ) ) }
gr <- rbindlist( gr )
fwrite( gr, file.path( DOUT, "corphq_sub_growth.csv" ) )
gr[ , cell := star( pr, p ) ]
for ( v in unique( gr$version ) ) { cat( "\n== growth 2012-2022, partial r of HQ:", v, "==\n" )
  print( dcast( gr[ version == v ], grp ~ construct + hq, value.var = "cell" )[ order( match( grp, names( GRP ) ) ) ] ) }
log_msg( "done" )
