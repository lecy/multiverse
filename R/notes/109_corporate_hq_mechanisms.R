## 109_corporate_hq_mechanisms.R
## Follow-up to R/notes/107 (HQ measures added to the lean model). Four questions:
##   A. determinants  which lean (and wider wealth) covariates explain HQ density?
##   B. measurement   does HQ load on the wealth construct of R/paper/94 (a measurement-model item)
##                    or stand apart from it?
##   C. channels      is HQ associated with the candidate mechanisms, given the lean set, and do
##                    they absorb HQ's association with the outcomes (mediation by adding M)?
##                      philanthropy        contributions received by 501(c)(3)s, foundation grants,
##                                          itemized individual contributions
##                      elite social capital golf clubs, business, civic and professional associations
##                      professionalization nonprofit employment and pay (BLS), filing rate
##                                          (filers / registered), revenue per filer
##   D. subsectors    Marquis, Davis & Glynn (2013, "Golfing Alone?"): corporate density grows
##                    elite-oriented nonprofits (arts, education), not social welfare. BMF registered
##                    public charities by NTEE: arts (A), education excl. higher ed (B, not B4x),
##                    human services (I-P), all other; SAMI outcomes.
## HQ measures: h_cbp100 (CBP 551114, 100+ employees), h_large (large public HQs, EDGAR),
## h_pub (all public HQs); SAMI form. Metros, 2011-2022; cs = 2022.
##
## Run from multiverse/: Rscript R/notes/109_corporate_hq_mechanisms.R > $MV_BUILD/logs/109.log 2>&1
## Output: $MV_BUILD/data/diagnostics/corphq_mech_*.csv

suppressWarnings( suppressPackageStartupMessages( {
  source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" ); source( "R/lib/geo_helpers.R" ); source( "R/lib/13_16_cov_helpers.R" ) } ) )
options( width = 220 )
DOUT <- file.path( BUILD, "data", "diagnostics" ); dir.create( DOUT, recursive = TRUE, showWarnings = FALSE )
YRS <- 2011:2022; CS_YEAR <- 2022L

LEAN <- c( "poverty_rate", "pct_65plus", "gini_m", "pct_nonwhite", "rel_frac", "age_sd",
           "s_pf_assets", "pct_ba", "turnout", "lag_g10", "s_gov_earn", "s_medicaid", "s_hist" )
FIXED <- "s_hist"
HQS <- c( h_cbp100 = "CBP 551114, 100+ employees", h_large = "Large public HQs (EDGAR)", h_pub = "Public-company HQs (EDGAR)" )
prt <- function( t, df ) t / sqrt( t^2 + df )
r2r <- function( x, d = 2 ) x[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, d ) else z ) ]

## ---- data -----------------------------------------------------------------------------------
p <- load_panel()[ cbsa_type == "metro" & year %in% YRS ]
sam_y <- function( y ) { y <- ifelse( y > 0, y, NA_real_ ); resid_logP( log( y ), p$logP, p$year ) }
sam_x <- function( x ) { ok <- is.finite( x ) & p$population > 0; z <- rep( NA_real_, length( x ) )
                         z[ ok ] <- flog( x[ ok ], p$population[ ok ] ); resid_logP( z, p$logP, p$year ) }
lg <- function( x ) log( ifelse( x > 0, x, NA_real_ ) )

## BMF registered public charities by subsector, county -> 2023 counties -> CBSA
bmf <- fread( file.path( OUT$npo, "ein_location_bmf.csv.gz" ), select = c( "year", "geoid", "ntee3", "subsec", "pf" ),
              colClasses = list( character = c( "geoid", "ntee3", "subsec" ) ) )[ year %in% YRS & subsec == "03" & !pf & !is.na( geoid ) ]
bmf[ , m := substr( ntee3, 1, 1 ) ]
bmf[ , grp := fcase( m == "A", "arts", m == "B" & !startsWith( ntee3, "B4" ), "educ",
                     m %in% LETTERS[ 9:16 ], "hums", default = "other" ) ]
bc <- dcast( bmf[ , .N, by = .( geoid, year, grp ) ], geoid + year ~ grp, value.var = "N", fill = 0 )
setnames( bc, c( "arts", "educ", "hums", "other" ), c( "n_arts", "n_educ", "n_hums", "n_other" ) )
rm( bmf ); gc()
bc <- harmonize_counties( bc, counts = c( "n_arts", "n_educ", "n_hums", "n_other" ) )
sp <- fread( file.path( OUT$geo, "county_spine.csv" ), colClasses = "character" )[ , .( geoid, cbsa ) ]
bc <- merge( bc, sp, by = "geoid" )[ cbsa != "" , lapply( .SD, sum ), by = .( cbsa, year ), .SDcols = patterns( "^n_" ) ]
p[ , cbsa_c := as.character( cbsa ) ]
p <- merge( p, bc[ , cbsa_c := cbsa ][ , cbsa := NULL ], by = c( "cbsa_c", "year" ), all.x = TRUE )
setorder( p, cbsa, year )

p[ , n_grass := n_bmf_c3pc - n_filer_c3 ]
p[ , `:=`( y_filer = sam_y( n_filer_c3 ), y_grass = sam_y( n_grass ), y_spend = sam_y( exp_c3_nohu ),
           y_arts = sam_y( n_arts ), y_educ = sam_y( n_educ ), y_hums = sam_y( n_hums ), y_other = sam_y( n_other ) ) ]
p[ , rel_frac := 1 - rel_hhi ]
p[ , `:=`( s_pf_assets = sam_x( pf_assets ), s_gov_earn = sam_x( gov_earn_sl ), s_medicaid = sam_x( tr_medicaid ),
           s_hist = sam_x( hist_pre1970 ) ) ]
p[ , `:=`( h_cbp100 = sam_x( cbp_hq_est100 ), h_large = sam_x( hq_pub_large ), h_pub = sam_x( hq_pub ) ) ]
## wealth construct items (R/paper/94) and other candidates
npf <- if ( "n_pf" %in% names( p ) ) p$n_pf else p$n_bmf_pf
p[ , `:=`( s_n_pf = sam_x( npf ), s_pf_grants = sam_x( pf_grants ), s_contrib = sam_x( contrib_total ),
           l_pcpi = lg( pcpi ), l_gdppw = lg( gdp_per_worker ), s_privwages = sam_x( qcew_priv_wages ),
           s_gdp = sam_x( gdp_real ), s_patents = sam_x( patents_frac ) ) ]
## mechanisms
p[ , `:=`( m_con = sam_x( con_c3 ),                              # contributions received, 501(c)(3)
           m_golf = sam_x( socap_n_golf ), m_bus = sam_x( socap_n_bus ), m_civic = sam_x( socap_n_civic ),
           m_prof = sam_x( socap_n_prof ),
           m_npo_emp = sam_x( bls_npo_emp ), m_npo_pay = lg( bls_npo_wages / bls_npo_emp ),
           m_wage_ratio = bls_wage_ratio,
           m_filerate = lg( n_filer_c3 / n_bmf_c3pc ), m_rev_filer = lg( rev_c3_nohu / n_filer_c3_nohu ),
           m_avgpay = lg( qcew_avg_pay ) ) ]
## association counts (CBP-based) are observed only in 2014 inside the window: the 2014 SAMI is
## carried to every year of the metro and treated as fixed (dropped from within models)
ASSN <- c( "m_golf", "m_bus", "m_civic", "m_prof" )
for ( v in ASSN ) p[ , ( v ) := get( v )[ year == 2014 ][ 1 ], by = cbsa ]
FIXED <- c( FIXED, ASSN )
MECH <- fread( text = "
var|label|channel
m_con|Contributions received by 501(c)(3)s (SAMI)|philanthropy
s_pf_grants|Foundation grants paid (SAMI)|philanthropy
s_contrib|Itemized individual contributions (SAMI)|philanthropy
m_golf|Golf clubs (SAMI)|elite social capital
m_bus|Business associations (SAMI)|elite social capital
m_civic|Civic associations (SAMI)|elite social capital
m_prof|Professional associations (SAMI)|elite social capital
m_npo_emp|Nonprofit employment, BLS (SAMI)|professionalization
m_npo_pay|Nonprofit pay per worker, BLS (log)|professionalization
m_wage_ratio|Nonprofit / private wage ratio, BLS|professionalization
m_filerate|Filing rate: filers / registered (log)|professionalization
m_rev_filer|Revenue per filer, excl. H/U (log)|professionalization
m_avgpay|Average private pay (log)|professionalization
", sep = "|" )
D <- p
cov_of <- function( v ) sum( is.finite( D[[ v ]] ) )
log_msg( "metro-years: ", nrow( D ), "; non-missing: ",
         paste( sprintf( "%s %d", c( MECH$var, "y_arts", "y_educ", "y_hums" ), sapply( c( MECH$var, "y_arts", "y_educ", "y_hums" ), cov_of ) ), collapse = ", " ) )

## ---- model engine ----------------------------------------------------------------------------
fit_one <- function( dd, y, xs, ident ) {
  dd <- dd[ , unique( c( "cbsa", "year", "logP", y, xs ) ), with = FALSE ]
  dd <- dd[ complete.cases( dd ) ]
  if ( ident == "within" ) xs <- setdiff( xs, FIXED )
  for ( v in xs ) set( dd, j = v, value = dd[[ v ]] / sd( dd[[ v ]] ) )
  set( dd, j = y, value = dd[[ y ]] / sd( dd[[ y ]] ) )
  setnames( dd, y, "yy" )
  rhs <- paste( xs, collapse = " + " )
  f <- switch( ident,
    cs     = as.formula( paste( "yy ~", rhs, "+ logP" ) ),
    pooled = as.formula( paste( "yy ~", rhs, "| year[logP]" ) ),
    within = as.formula( paste( "yy ~", rhs, "+ logP | cbsa + year" ) ) )
  vc <- switch( ident, cs = "hetero", pooled = ~cbsa, within = ~cbsa )
  r <- feols( f, data = dd, vcov = vc )
  ct <- coeftable( r ); ct <- ct[ rownames( ct ) %in% xs, , drop = FALSE ]
  G <- uniqueN( dd$cbsa ); df <- G - length( xs ) - 2
  data.table( term = rownames( ct ), est = ct[ , 1 ], t = ct[ , 3 ], p = ct[ , 4 ], pr = prt( ct[ , 3 ], df ),
              n = nobs( r ), metros = G, r2 = as.numeric( r2( r, if ( ident == "within" ) "wr2" else "r2" ) ) )
}
fit3 <- function( y, xs, idents = c( "cs", "pooled", "within" ) ) rbindlist( lapply( idents, function( id ) {
  dd <- if ( id == "cs" ) D[ year == CS_YEAR ] else D
  fit_one( dd, y, xs, id )[ , ident := id ] } ) )

## ---- A. determinants of HQ density ----------------------------------------------------------------
WIDE <- c( "l_pcpi", "s_gdp", "s_patents", "s_pf_grants", "s_n_pf", "s_contrib" )
detA <- rbindlist( lapply( names( HQS ), function( h ) rbind(
  fit3( h, LEAN, c( "cs", "pooled" ) )[ , set := "lean" ],
  fit3( h, c( LEAN, WIDE ), c( "cs", "pooled" ) )[ , set := "lean+wealth" ] )[ , hq := h ] ) )
fwrite( detA, file.path( DOUT, "corphq_mech_determinants.csv" ) )
cat( "\n== A. HQ density (SAMI, standardized) on the lean covariates: standardized coefficient (cs 2022 / pooled 2011-22) ==\n" )
w <- dcast( detA[ set == "lean" ], term ~ hq + ident, value.var = "est" )
print( r2r( w[ order( -abs( h_cbp100_cs ) ) ] ) )
cat( "\n-- partial r, lean set --\n" )
print( r2r( dcast( detA[ set == "lean" ], term ~ hq + ident, value.var = "pr" )[ order( -abs( h_cbp100_cs ) ) ] ) )
cat( "\n-- R2 (includes log P; HQ is already size-adjusted, so log P adds ~0) --\n" )
print( r2r( unique( detA[ , .( hq, set, ident, r2 ) ] )[ , dcast( .SD, hq + set ~ ident, value.var = "r2" ) ], 3 ) )
cat( "\n-- lean + wealth items: partial r of the wealth items --\n" )
print( r2r( dcast( detA[ set == "lean+wealth" & term %in% WIDE ], term ~ hq + ident, value.var = "pr" ) ) )

## ---- B. measurement: wealth construct with and without HQ (2022) ----------------------------------
WEALTH <- c( "s_pf_assets", "s_n_pf", "s_pf_grants", "s_contrib", "l_pcpi", "l_gdppw", "s_privwages" )
X22 <- D[ year == CS_YEAR ]
rlp <- function( z ) resid( lm( z ~ X22$logP, na.action = na.exclude ) )   # as the model sees them
alpha_of <- function( M ) { k <- ncol( M ); R <- cor( M ); ( k / ( k - 1 ) ) * ( 1 - k / sum( R ) ) }
meas <- rbindlist( lapply( c( "none", names( HQS ) ), function( h ) {
  items <- c( WEALTH, if ( h != "none" ) h )
  M <- as.matrix( X22[ , lapply( .SD, rlp ), .SDcols = items ] ); M <- M[ complete.cases( M ), ]
  pc <- prcomp( M, scale. = TRUE ); ld <- pc$rotation[ , 1 ] * pc$sdev[ 1 ]; if ( sum( ld ) < 0 ) ld <- -ld
  fa <- tryCatch( factanal( M, factors = 1 )$loadings[ , 1 ], error = function( e ) rep( NA_real_, ncol( M ) ) )
  if ( sum( fa, na.rm = TRUE ) < 0 ) fa <- -fa
  data.table( added = h, item = items, pc1_loading = ld, fa_loading = fa,
              pc1_share = pc$sdev[ 1 ]^2 / sum( pc$sdev^2 ), alpha = alpha_of( M ), metros = nrow( M ) )
} ) )
fwrite( meas, file.path( DOUT, "corphq_mech_measurement.csv" ) )
cat( "\n== B. wealth construct (2022, items residualized on log P): PC1 and 1-factor loadings ==\n" )
print( r2r( dcast( meas, item ~ added, value.var = "fa_loading" ) ) )
print( r2r( unique( meas[ , .( added, pc1_share, alpha, metros ) ] ), 3 ) )
cat( "-- correlation of each HQ measure with the wealth items (2022, residualized on log P) --\n" )
print( r2r( as.data.table( sapply( names( HQS ), function( h ) sapply( WEALTH, function( v ) cor( rlp( X22[[ h ]] ), rlp( X22[[ v ]] ), use = "complete.obs" ) ) ), keep.rownames = "item" ) ) )

## ---- C. channels ----------------------------------------------------------------------------------
## C1: does HQ predict the channel, given the lean set? (channel on the left)
c1 <- rbindlist( lapply( names( HQS ), function( h ) rbindlist( lapply( MECH$var, function( m ) {
  xs <- c( setdiff( LEAN, m ), h )
  fit3( m, xs, if ( m %in% ASSN ) c( "cs", "pooled" ) else c( "cs", "pooled", "within" ) )[ term == h ][ , `:=`( hq = h, mech = m ) ] } ) ) ) )
c1 <- merge( c1, MECH, by.x = "mech", by.y = "var" )
fwrite( c1, file.path( DOUT, "corphq_mech_channels.csv" ) )
cat( "\n== C1. partial r of HQ on each channel variable, given the lean set (cs / pooled / within) ==\n" )
c1[ , cell := sprintf( "%5.2f%s", pr, fifelse( p < .01, "**", fifelse( p < .05, "* ", "  " ) ) ) ]
print( dcast( c1, channel + label ~ hq + ident, value.var = "cell" )[ order( channel ) ] )
cat( "   n (metro-years, pooled):\n" ); print( unique( c1[ ident == "pooled" & hq == "h_cbp100", .( label, n, metros ) ] ) )

## C2: mediation. HQ's partial r for each outcome in lean + HQ vs lean + HQ + channel (same sample)
OUTC <- c( y_filer = "filers", y_grass = "grassroots", y_spend = "spending" )
G <- CJ( hq = c( "h_cbp100", "h_large" ), y = names( OUTC ), m = MECH$var, id = c( "cs", "pooled" ), sorted = FALSE )
c2 <- rbindlist( lapply( seq_len( nrow( G ) ), function( i ) {
  h <- G$hq[ i ]; y <- G$y[ i ]; m <- G$m[ i ]; id <- G$id[ i ]
  dd <- if ( id == "cs" ) D[ year == CS_YEAR ] else D
  dd <- dd[ is.finite( get( m ) ) ]
  a <- fit_one( dd, y, c( setdiff( LEAN, m ), h ), id )
  b <- fit_one( dd, y, c( setdiff( LEAN, m ), h, m ), id )
  data.table( hq = h, outcome = OUTC[[ y ]], mech = m, ident = id,
              pr_hq = a[ term == h, pr ], pr_hq_with_m = b[ term == h, pr ], pr_m = b[ term == m, pr ], n = b$n[ 1 ] )
} ) )
c2 <- merge( c2, MECH, by.x = "mech", by.y = "var" )
c2[ , shrink := pr_hq_with_m - pr_hq ]
fwrite( c2, file.path( DOUT, "corphq_mech_mediation.csv" ) )
cat( "\n== C2. mediation: CBP 100+ partial r without -> with the channel variable (pooled 2011-22) ==\n" )
c2[ , cell := sprintf( "%.2f -> %.2f", pr_hq, pr_hq_with_m ) ]
print( dcast( c2[ hq == "h_cbp100" & ident == "pooled" ], channel + label ~ outcome, value.var = "cell" )[ order( channel ) ] )
cat( "-- same, cs 2022 --\n" )
print( dcast( c2[ hq == "h_cbp100" & ident == "cs" ], channel + label ~ outcome, value.var = "cell" )[ order( channel ) ] )

## ---- D. subsectors (Golfing Alone) ------------------------------------------------------------------
SUB <- c( y_arts = "arts (A)", y_educ = "education excl. higher ed (B)", y_hums = "human services (I-P)", y_other = "all other" )
dD <- rbindlist( lapply( names( HQS ), function( h ) rbindlist( lapply( names( SUB ), function( y )
  fit3( y, c( LEAN, h ) )[ term == h ][ , `:=`( hq = h, outcome = SUB[[ y ]] ) ] ) ) ) )
## change 2012-2022 on the 2012 HQ measure, 2012 SAMI and 2012 lean
a <- D[ year == 2012 ]; z <- D[ year == 2022, c( "cbsa", names( SUB ) ), with = FALSE ]
setnames( z, names( SUB ), paste0( names( SUB ), "_22" ) ); a <- merge( a, z, by = "cbsa" )
chD <- rbindlist( lapply( names( HQS ), function( h ) rbindlist( lapply( names( SUB ), function( y ) {
  xs <- c( LEAN, y, h )
  dd <- a[ , c( "cbsa", "logP", paste0( y, "_22" ), xs ), with = FALSE ][ complete.cases( a[ , c( "logP", paste0( y, "_22" ), xs ), with = FALSE ] ) ]
  dd[ , dy := get( paste0( y, "_22" ) ) - get( y ) ]
  for ( x in xs ) set( dd, j = x, value = dd[[ x ]] / sd( dd[[ x ]] ) )
  r <- feols( as.formula( paste( "dy ~", paste( xs, collapse = " + " ), "+ logP" ) ), dd, vcov = "hetero" )
  ct <- coeftable( r ); data.table( hq = h, outcome = SUB[[ y ]], ident = "change", term = h, est = ct[ h, 1 ], t = ct[ h, 3 ], p = ct[ h, 4 ],
                                     pr = prt( ct[ h, 3 ], nobs( r ) - length( xs ) - 2 ), n = nobs( r ), metros = nobs( r ), r2 = NA_real_ )
} ) ) ) )
dD <- rbind( dD, chD, fill = TRUE )
fwrite( dD, file.path( DOUT, "corphq_mech_subsectors.csv" ) )
cat( "\n== D. subsector SAMIs (BMF registered public charities) on lean + HQ: partial r of HQ ==\n" )
dD[ , cell := sprintf( "%5.2f%s", pr, fifelse( p < .01, "**", fifelse( p < .05, "* ", "  " ) ) ) ]
print( dcast( dD, hq + outcome ~ factor( ident, c( "cs", "pooled", "within", "change" ) ), value.var = "cell" ) )
log_msg( "done" )
