## 107_corporate_hq_addone.R
## Do the corporate-headquarters measures (step 28; notes/corporate-hq-measures.md) belong in the
## unified model? Adds each one to the 13-covariate lean model of R/paper/94 (BLOCKS_LEAN), one at a
## time, the same way R/paper/95 tested market concentration.
##
##   addone   lean + one HQ measure: cross-section 2022, pooled 2011-2022 (year FE, log P slope by
##            year), within (metro + year FE); outcomes filers, grassroots, spending (SAMIs).
##            Partial r of the measure, delta R2, how far the lean terms move, VIF.
##   pair     large public HQs + CBP 100+ establishments together
##   change   2012-2022 change in each SAMI on the 2012 HQ measure, the 2012 SAMI and the 2012 lean
##            covariates (HQ measured before the change)
##
## Common sample: metros with every measure, 2011-2022 (hq_pub_large starts in 2011).
## Lean covariates are built as in 94's build part (rates as is; dollar totals in SAMI form;
## religious fractionalization = 1 - HHI). HQ measures enter in SAMI form: flog(x, pop), resid on log P by year.
##
## Run from multiverse/ (R_ENVIRON_USER pointing at the .Renviron that sets MV_BUILD):
##   Rscript R/notes/107_corporate_hq_addone.R > $MV_BUILD/logs/107.log 2>&1
## Output: $MV_BUILD/data/diagnostics/corphq_addone_{models,summary,change}.csv

suppressWarnings( suppressPackageStartupMessages( {
  source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" ) } ) )
options( width = 220 )
DOUT <- file.path( BUILD, "data", "diagnostics" ); dir.create( DOUT, recursive = TRUE, showWarnings = FALSE )
YRS <- 2011:2022; CS_YEAR <- 2022L

LEAN <- c( "poverty_rate", "pct_65plus", "gini_m", "pct_nonwhite", "rel_frac", "age_sd",
           "s_pf_assets", "pct_ba", "turnout", "lag_g10", "s_gov_earn", "s_medicaid", "s_hist" )
FIXED <- "s_hist"
OUTC <- c( y_filer = "filers", y_grass = "grassroots", y_spend = "spending" )
HQ <- c( h_pub = "hq_pub", h_large = "hq_pub_large", h_cbp = "cbp_hq_est", h_cbp100 = "cbp_hq_est100", h_cbpemp = "cbp_hq_emp" )
LAB <- c( h_pub = "Public-company HQs (EDGAR)", h_large = "Large public HQs (EDGAR)", h_cbp = "CBP 551114 establishments",
          h_cbp100 = "CBP 551114, 100+ employees", h_cbpemp = "CBP 551114 employment" )

prt <- function( t, df ) t / sqrt( t^2 + df )
vif_of <- function( X ) { R <- cor( X, use = "pairwise.complete.obs" ); setNames( diag( solve( R ) ), colnames( X ) ) }

## ---- data -----------------------------------------------------------------------------------
p <- load_panel()[ cbsa_type == "metro" & year %in% YRS ]
miss <- setdiff( c( HQ, "pf_assets", "gov_earn_sl", "tr_medicaid", "hist_pre1970", "rel_hhi" ), names( p ) )
if ( length( miss ) ) stop( "missing in panel: ", paste( miss, collapse = ", " ) )
sam_y <- function( y ) { y <- ifelse( y > 0, y, NA_real_ ); resid_logP( log( y ), p$logP, p$year ) }
sam_x <- function( x ) { ok <- is.finite( x ) & p$population > 0; z <- rep( NA_real_, length( x ) )
                         z[ ok ] <- flog( x[ ok ], p$population[ ok ] ); resid_logP( z, p$logP, p$year ) }
p[ , n_grass := n_bmf_c3pc - n_filer_c3 ]
p[ , `:=`( y_filer = sam_y( n_filer_c3 ), y_grass = sam_y( n_grass ), y_spend = sam_y( exp_c3_nohu ) ) ]
p[ , rel_frac := 1 - rel_hhi ]
p[ , `:=`( s_pf_assets = sam_x( pf_assets ), s_gov_earn = sam_x( gov_earn_sl ), s_medicaid = sam_x( tr_medicaid ),
           s_hist = sam_x( hist_pre1970 ) ) ]
for ( v in names( HQ ) ) set( p, j = v, value = sam_x( p[[ HQ[[ v ]] ]] ) )
D <- p[ , c( "cbsa", "cbsa_title", "year", "logP", names( OUTC ), LEAN, names( HQ ) ), with = FALSE ]
Ds <- D[ complete.cases( D[ , c( names( OUTC ), LEAN, names( HQ ) ), with = FALSE ] ) ]
log_msg( "common sample: ", nrow( Ds ), " metro-years, ", uniqueN( Ds$cbsa ), " metros, ", min( Ds$year ), "-", max( Ds$year ) )

## ---- model engine (as in R/paper/95) ------------------------------------------------------------
fit_one <- function( dd, y, xs, ident ) {
  dd <- dd[ , c( "cbsa", "year", "logP", y, xs ), with = FALSE ]
  dd <- dd[ complete.cases( dd ) ]
  if ( ident == "within" ) xs <- setdiff( xs, FIXED )
  for ( v in xs ) set( dd, j = v, value = dd[[ v ]] / sd( dd[[ v ]] ) )
  setnames( dd, y, "yy" )
  rhs <- paste( xs, collapse = " + " )
  f <- switch( ident,
    cs     = as.formula( paste( "yy ~", rhs, "+ logP" ) ),
    pooled = as.formula( paste( "yy ~", rhs, "| year[logP]" ) ),
    within = as.formula( paste( "yy ~", rhs, "+ logP | cbsa + year" ) ) )
  vc <- switch( ident, cs = "hetero", pooled = ~cbsa, within = ~cbsa )
  r <- feols( f, data = dd, vcov = vc )
  ct <- coeftable( r ); ct <- ct[ rownames( ct ) %in% xs, , drop = FALSE ]
  G <- uniqueN( dd$cbsa ); K <- length( xs ) + 1; df <- G - K - 1
  data.table( term = rownames( ct ), est = ct[ , 1 ], se = ct[ , 2 ], t = ct[ , 3 ], p = ct[ , 4 ],
              pr = prt( ct[ , 3 ], df ), n = nobs( r ), metros = G,
              r2 = as.numeric( r2( r, if ( ident == "within" ) "wr2" else "r2" ) ) )
}
run_set <- function( xs, label, data = Ds, idents = c( "cs", "pooled", "within" ) ) {
  rbindlist( lapply( idents, function( id ) {
    dd <- if ( id == "cs" ) data[ year == CS_YEAR ] else data
    rbindlist( lapply( names( OUTC ), function( y )
      fit_one( dd, y, xs, id )[ , `:=`( outcome = OUTC[[ y ]], ident = id, model = label ) ] ) ) } ) )
}

## ---- add one ------------------------------------------------------------------------------------
base <- run_set( LEAN, "lean" )
add  <- rbindlist( lapply( names( HQ ), function( v ) run_set( c( LEAN, v ), v ) ) )
pair <- run_set( c( LEAN, "h_large", "h_cbp100" ), "h_large+h_cbp100" )
fwrite( rbind( base, add, pair ), file.path( DOUT, "corphq_addone_models.csv" ) )

b <- base[ , .( term, outcome, ident, pr_base = pr, r2_base = r2 ) ]
sm <- add[ term == model, .( var = model, outcome, ident, est, pr, t, p ) ]
sm <- merge( sm, unique( add[ , .( var = model, outcome, ident, r2 ) ] ), by = c( "var", "outcome", "ident" ) )
sm <- merge( sm, unique( b[ , .( outcome, ident, r2_base ) ] ), by = c( "outcome", "ident" ) )
sm[ , d_r2 := r2 - r2_base ]
mv <- merge( add[ term != model, .( var = model, term, outcome, ident, pr ) ],
             b[ , .( term, outcome, ident, pr_base ) ], by = c( "term", "outcome", "ident" ) )
mv <- mv[ , .( max_move = max( abs( pr - pr_base ) ), most_moved = term[ which.max( abs( pr - pr_base ) ) ],
               move = ( pr - pr_base )[ which.max( abs( pr - pr_base ) ) ] ), by = .( var, outcome, ident ) ]
sm <- merge( sm, mv, by = c( "var", "outcome", "ident" ) )
D22 <- Ds[ year == CS_YEAR ]
vf <- rbindlist( lapply( names( HQ ), function( v ) {
  X <- as.matrix( D22[ , lapply( .SD, function( z ) resid( lm( z ~ D22$logP ) ) ), .SDcols = c( LEAN, v ) ] )
  vv <- vif_of( X ); data.table( var = v, vif = vv[[ v ]], max_vif = max( vv ) ) } ) )
sm <- merge( sm, vf, by = "var" )
sm[ , label := LAB[ var ] ]
fwrite( sm, file.path( DOUT, "corphq_addone_summary.csv" ) )

r2r <- function( x ) x[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, 3 ) else z ) ]
cat( "\n== lean baseline R2 ==\n" ); print( r2r( dcast( unique( base[ , .( outcome, ident, r2 ) ] ), outcome ~ ident, value.var = "r2" ) ) )
cat( "\n== partial r of the added HQ measure (ident_outcome) ==\n" )
print( r2r( dcast( sm, label ~ ident + outcome, value.var = "pr" ) ) )
cat( "\n== p-value of the added HQ measure ==\n" )
print( r2r( dcast( sm, label ~ ident + outcome, value.var = "p" ) ) )
cat( "\n== delta R2 ==\n" ); print( r2r( dcast( sm, label ~ ident + outcome, value.var = "d_r2" ) ) )
cat( "\n== largest move in a lean term's partial r ==\n" )
print( sm[ , .( label, outcome, ident, max_move = round( max_move, 2 ), most_moved, move = round( move, 2 ), vif = round( vif, 2 ), max_vif = round( max_vif, 2 ) ) ][ order( ident, outcome, label ) ], nrows = 100 )
cat( "\n== pair: large public HQs + CBP 100+ ==\n" )
print( r2r( dcast( pair[ term %in% names( HQ ) ], term ~ ident + outcome, value.var = "pr" ) ) )

## ---- change 2012-2022 ---------------------------------------------------------------------------
a <- D[ year == 2012 ]; z <- D[ year == 2022, c( "cbsa", names( OUTC ) ), with = FALSE ]
setnames( z, names( OUTC ), paste0( names( OUTC ), "_22" ) )
a <- merge( a, z, by = "cbsa" )
res <- list()
for ( y in names( OUTC ) ) for ( v in c( "none", names( HQ ) ) ) {
  xs <- c( LEAN, y, if ( v != "none" ) v )
  dd <- a[ , c( "cbsa", "logP", paste0( y, "_22" ), LEAN, y, names( HQ ) ), with = FALSE ]
  dd <- dd[ complete.cases( dd ) ]                          # same metros for every measure
  dd[ , dy := get( paste0( y, "_22" ) ) - get( y ) ]
  for ( x in xs ) set( dd, j = x, value = dd[[ x ]] / sd( dd[[ x ]] ) )
  r <- feols( as.formula( paste( "dy ~", paste( xs, collapse = " + " ), "+ logP" ) ), dd, vcov = "hetero" )
  ct <- coeftable( r ); df <- nobs( r ) - length( xs ) - 2
  tm <- if ( v == "none" ) y else v
  res[[ length( res ) + 1 ]] <- data.table( outcome = OUTC[[ y ]], var = v, term = tm, est = ct[ tm, 1 ], t = ct[ tm, 3 ],
                                            p = ct[ tm, 4 ], pr = prt( ct[ tm, 3 ], df ), n = nobs( r ), r2 = as.numeric( r2( r, "r2" ) ) )
}
ch <- rbindlist( res )
fwrite( ch, file.path( DOUT, "corphq_addone_change.csv" ) )
cat( "\n== change 2012-2022: partial r (p) of the 2012 HQ measure ==\n" )
ch[ , cell := sprintf( "%.2f (%.3f)", pr, p ) ]
print( dcast( ch[ var != "none" ][ , label := LAB[ var ] ], label ~ outcome, value.var = "cell" ) )
log_msg( "done" )
