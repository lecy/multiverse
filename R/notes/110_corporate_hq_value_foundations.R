## 110_corporate_hq_value_foundations.R
## Follow-up to R/notes/107 and 109. Two questions:
##   E. firm value   does the public float of headquartered firms (hq_float, step 28 A6) predict
##                   nonprofit spending, and its 2012-2022 growth, better than HQ counts? Same
##                   comparison for the number of filers and grassroots organizations.
##   F. corporate    can company-sponsored foundations be separated from other private
##      foundations  foundations, and does HQ density work through them?
##                   A private foundation is classed as corporate when SEC or SUF holds (main) or any
##                   of the three (broad):
##                     T21  its NTEE code is T21 (corporate foundations) and its name lacks "FAMILY";
##                     SEC  its name, minus foundation words, equals the name of an SEC registrant
##                          (any year 2000-2024), minus legal suffixes ("WELLS FARGO FOUNDATION" =
##                          "WELLS FARGO & COMPANY/MN") headquartered in the same state; a one-word
##                          name that is a common surname in foundation names is not matched; a
##                          generic last word of the registrant name
##                          (FINANCIAL, INDUSTRIES, ...) may also be dropped;
##                     SUF  its name has a corporate suffix just before a foundation word
##                          ("ACME TOOL COMPANY FOUNDATION", "FIRST NATIONAL BANK CHARITABLE FUND"),
##                          which also catches private and non-SEC firms.
##                   Names: the unified BMF (panel990), current names. Foundation data: SOI 990-PF
##                   extracts 2011-15 and 2019, e-file 2020-24 (as in 06_npo_assemble.R; 2016-18
##                   are missing in the SOI and skipped here). Location: e-file geocode, else the BMF
##                   location of the nearest year.
##   H. absorption   which lean block absorbs the HQ association (HQ alone, + one block, lean minus one
##                   block), with the foundation block as total, non-corporate and corporate assets
##                   (added 2026-11-28; corphq_absorb.csv, metro foundation split corphq_corpfdn_metro.csv)
## Lean model, SAMI form, metros 2011-2022 (cs = 2022), as in 107/109.
##
## Run from multiverse/: Rscript R/notes/110_corporate_hq_value_foundations.R > $MV_BUILD/logs/110.log 2>&1
## MV_PF_ROOT: build that holds data/npo/orgyear_*pf.parquet and raw/panel990/bmf (default D:/MV_CLEAN/build)
## Output: $MV_BUILD/data/diagnostics/corphq_value_*.csv, corphq_corpfdn_*.csv

suppressWarnings( suppressPackageStartupMessages( {
  source( "R/lib/00_setup.R" ); source( "R/lib/40_multiverse.R" ); source( "R/lib/geo_helpers.R" ); source( "R/lib/13_16_cov_helpers.R" )
  library( arrow ) } ) )
options( width = 220 )
DOUT <- file.path( BUILD, "data", "diagnostics" ); dir.create( DOUT, recursive = TRUE, showWarnings = FALSE )
PF_ROOT <- Sys.getenv( "MV_PF_ROOT", "D:/MV_CLEAN/build" )
YRS <- 2011:2022; CS_YEAR <- 2022L

LEAN <- c( "poverty_rate", "pct_65plus", "gini_m", "pct_nonwhite", "rel_frac", "age_sd",
           "s_pf_assets", "pct_ba", "turnout", "lag_g10", "s_gov_earn", "s_medicaid", "s_hist" )
FIXED <- "s_hist"
HQ <- c( h_float = "Public float of HQ firms (EDGAR XBRL)", h_large = "Large public HQs (EDGAR)",
         h_pub = "Public-company HQs (EDGAR)", h_cbp100 = "CBP 551114, 100+ employees" )
OUTC <- c( y_filer = "filers", y_grass = "grassroots", y_spend = "spending" )
prt <- function( t, df ) t / sqrt( t^2 + df )
r2r <- function( x, d = 2 ) x[ , lapply( .SD, function( z ) if ( is.numeric( z ) ) round( z, d ) else z ) ]

## ============================================================================
## F0. corporate foundations: classify, locate, sum to county-year
## ============================================================================
norm <- function( x ) {
  x <- toupper( x )
  x <- gsub( "/[A-Z]{2,3}/?\\s*$", "", x )          # EDGAR state suffix: "/MN", "/DE/"
  x <- gsub( "&", " AND ", x, fixed = TRUE )
  x <- gsub( "[^A-Z0-9 ]", " ", x )
  x <- gsub( "\\bTHE\\b", " ", x )
  gsub( "\\s+", " ", trimws( x ) )
}
LEGAL <- "\\b(INC|INCORPORATED|CORP|CORPORATION|CO|COMPANY|COMPANIES|LTD|LIMITED|LLC|L L C|LP|L P|PLC|NA|N A|HOLDINGS?|GROUP|BANCORP(ORATION)?|BANCSHARES|NV|SA|AG)\\b"
FWORDS <- "\\b(FOUNDATIONS?|FDN|FNDTN|FOUND|CHARITABLE|CHARITY|CHARITIES|TRUST|TR|FUNDS?|GIVING|PROGRAM|PHILANTHROPIES|PHILANTHROPY|COMMUNITY|INC|CORP|CORPORATION)\\b"
GENERIC <- "\\s(FINANCIAL|INDUSTRIES|INTERNATIONAL|ENTERPRISES|SYSTEMS|TECHNOLOGIES|TECHNOLOGY|BRANDS|STORES|SOLUTIONS|SERVICES|RESOURCES|PRODUCTS|ENERGY|INDUSTRIAL|CORPORATE|AMERICA|USA|US)$"
core_of <- function( x, words ) gsub( "\\s+", " ", trimws( gsub( words, " ", x ) ) )

## SEC registrant cores (every name a CIK filed under, 2000-2024)
sec <- unique( fread( file.path( OUT$cov, "sec_hq_firm_year.csv.gz" ), select = c( "cik", "name", "geoid" ),
                     colClasses = list( character = "geoid" ) )[ , st := substr( geoid, 1, 2 ) ][ , .( cik, name, st ) ] )
sec[ , c1 := core_of( norm( name ), LEGAL ) ]
sec[ , c2 := sub( GENERIC, "", c1 ) ]
SEC_CS <- unique( rbind( sec[ , .( core = c1, st ) ], sec[ nchar( c2 ) >= 5 & grepl( " ", c1 ), .( core = c2, st ) ] ) )[ nchar( core ) >= 4 ]

## private foundations, org-years
rdp <- function( f ) as.data.table( read_parquet( file.path( PF_ROOT, "data", "npo", f ) ) )
soipf <- rdp( "orgyear_soi_pf.parquet" )[ year %in% c( 2011:2015, 2019 ), .( ein, year, assets, grants_paid ) ]
efpf  <- rdp( "orgyear_efile_pf.parquet" )[ year %in% 2020:2024, .( ein, year, assets, grants_paid, ntee3, geoid ) ]
pf <- rbind( soipf[ , `:=`( ntee3 = NA_character_, geoid = NA_character_ ) ], efpf )
pf[ , ein := sprintf( "%09d", as.integer( ein ) ) ]
pf <- pf[ !is.na( ein ) ]
for ( v in c( "assets", "grants_paid" ) ) set( pf, i = which( !is.finite( pf[[ v ]] ) | pf[[ v ]] < 0 | pf[[ v ]] > 2e11 ), j = v, value = NA_real_ )

## location: e-file geocode, else BMF location of the nearest year
loc <- fread( file.path( OUT$npo, "ein_location_bmf.csv.gz" ), select = c( "EIN", "year", "geoid", "ntee3" ),
              colClasses = list( character = c( "EIN", "geoid", "ntee3" ) ) )[ !is.na( geoid ) & EIN %in% pf$ein ]
setnames( loc, c( "EIN", "year", "geoid", "ntee3" ), c( "ein", "ybmf", "g_bmf", "ntee_bmf" ) )
setkey( loc, ein, ybmf )
pf[ , rowid := .I ]
j <- loc[ pf[ , .( ein, ybmf = year, rowid ) ], on = .( ein, ybmf ), roll = "nearest" ]
pf[ j, on = "rowid", `:=`( g_bmf = i.g_bmf, ntee_bmf = i.ntee_bmf ) ]
pf[ , geoid := fcoalesce( fifelse( nzchar( geoid ), geoid, NA_character_ ), g_bmf ) ]
nb <- fread( file.path( OUT$npo, "ein_ntee_best.csv.gz" ), colClasses = "character" )
pf <- merge( pf, nb[ , .( ein = EIN, ntee_best ) ], by = "ein", all.x = TRUE )
pf[ , ntee := toupper( fcoalesce( ntee_best, ntee_bmf, ntee3 ) ) ]

## names: unified BMF
bmfn <- as.data.table( open_dataset( file.path( PF_ROOT, "raw", "panel990", "bmf", "bmf_unified_geocoded.parquet" ) ) |>
  dplyr::select( ein, org_name_display, org_name_raw ) |> dplyr::collect() )
bmfn[ , ein := sprintf( "%09d", as.integer( gsub( "[^0-9]", "", ein ) ) ) ]
bmfn <- unique( bmfn[ ein %in% pf$ein ], by = "ein" )
nm <- bmfn[ , .( ein, name = fcoalesce( org_name_raw, org_name_display ) ) ]
nm[ , nn := norm( name ) ]
nm[ , fcore := core_of( core_of( nn, FWORDS ), LEGAL ) ]
SUF_RX <- "\\b(INC|INCORPORATED|CORP|CORPORATION|CO|COMPANY|COMPANIES|LTD|LLC|BANCORP|BANK|BANKS|INDUSTRIES)\\s+(CHARITABLE\\s+|EDUCATIONAL\\s+|EMPLOYEES\\s+)?(FOUNDATION|FDN|FUND|GIVING)\\b"
## surnames: words that follow a first name in foundation names ("JOHN A KNIGHT FOUNDATION",
## "THE CLARK FAMILY FOUNDATION"); a one-word core that is a surname is not matched
sn1 <- sub( "^[A-Z]+ ([A-Z] )?([A-Z]+) (AND [A-Z]+ )?(FAMILY )?(CHARITABLE )?FOUNDATION.*$", "\\2",
            grep( "^[A-Z]+ ([A-Z] )?[A-Z]+ (AND [A-Z]+ )?(FAMILY )?(CHARITABLE )?FOUNDATION", nm$nn, value = TRUE ) )
sn2 <- sub( "^([A-Z]+) FAMILY .*$", "\\1", grep( "^[A-Z]+ FAMILY ", nm$nn, value = TRUE ) )
SURN <- names( which( table( c( sn1, sn2 ) ) >= 3 ) )
## foundation state (modal over its records)
fst <- pf[ !is.na( geoid ), .( st = names( which.max( table( substr( geoid, 1, 2 ) ) ) ) ), by = ein ]
nm <- merge( nm, fst, by = "ein", all.x = TRUE )
nm[ , one := !grepl( " ", fcore ) ]
nm[ , r_sec := FALSE ]
nm[ SEC_CS, on = .( fcore = core, st ), r_sec := TRUE ]
nm[ r_sec & ( nchar( fcore ) < 4 | ( one & fcore %in% SURN ) ), r_sec := FALSE ]
nm[ , r_suf := grepl( SUF_RX, nn ) ]
log_msg( "surname list: ", length( SURN ), " words; SEC-name matches: ", nm[ r_sec == TRUE, .N ] )
pf <- merge( pf, nm[ , .( ein, name, fcore, r_sec, r_suf ) ], by = "ein", all.x = TRUE )
pf[ is.na( r_sec ), `:=`( r_sec = FALSE, r_suf = FALSE ) ]
pf[ , r_t21 := ntee %in% "T21" & !grepl( "\bFAMILY\b", toupper( name ) ) ]
## main definition: name evidence (SEC, SUF); T21 alone is unreliable (Wyss, Fairholme and other family
## foundations are coded T21) and enters only the broad variant. Manual exclusions: family or conversion
## foundations that share a registrant name in their state.
NOT_CORP <- c( "WILLIAM PENN", "ALLEGHENY", "QUANTUM" )
pf[ fcore %in% NOT_CORP, r_sec := FALSE ]
pf[ , corp := r_sec | r_suf ]
pf[ , corp_broad := corp | r_t21 ]

## audit
ey <- pf[ , .( corp = any( corp ), corp_broad = any( corp_broad ), r_t21 = any( r_t21 ), r_sec = any( r_sec ), r_suf = any( r_suf ),
               assets = max( assets, na.rm = TRUE ), grants = max( grants_paid, na.rm = TRUE ), name = name[ 1 ] ), by = ein ]
ey[ !is.finite( assets ), assets := NA ]; ey[ !is.finite( grants ), grants := NA ]
cat( "\n== F0. foundations classed corporate (EINs, max assets / grants in any year, $bn nominal) ==\n" )
print( ey[ , .( eins = .N, assets_bn = round( sum( assets, na.rm = TRUE ) / 1e9 ), grants_bn = round( sum( grants, na.rm = TRUE ) / 1e9 ) ),
           keyby = .( corp, r_t21, r_sec, r_suf ) ] )
cat( "\n-- largest 30 corporate foundations by assets (audit) --\n" )
print( ey[ corp == TRUE ][ order( -assets ) ][ 1:30, .( name, assets_mn = round( assets / 1e6 ), grants_mn = round( grants / 1e6 ), r_t21, r_sec, r_suf ) ] )
cat( "\n-- largest 30 SEC-name matches that are not T21 / suffix (false-positive check) --\n" )
print( ey[ r_sec & !r_t21 & !r_suf ][ order( -assets ) ][ 1:30, .( name, assets_mn = round( assets / 1e6 ), grants_mn = round( grants / 1e6 ) ) ] )
cat( "\n-- largest 15 non-corporate foundations with 'CORPORATE' or a firm-like word in the name (missed?) --\n" )
print( ey[ corp == FALSE & grepl( "CORPORATE|COMPANY|CORP\\b|BANK|INC FOUNDATION", toupper( name ) ) ][ order( -assets ) ][ 1:15, .( name, assets_mn = round( assets / 1e6 ) ) ] )
fwrite( ey[ corp == TRUE ][ order( -assets ) ], file.path( DOUT, "corphq_corpfdn_list.csv" ) )

nat <- pf[ , .( corp_share_assets = sum( assets[ corp ], na.rm = TRUE ) / sum( assets, na.rm = TRUE ),
                corp_share_grants = sum( grants_paid[ corp ], na.rm = TRUE ) / sum( grants_paid, na.rm = TRUE ),
                corp_share_n = mean( corp ), corp_grants_bn = sum( grants_paid[ corp ], na.rm = TRUE ) / 1e9,
                broad_share_assets = sum( assets[ corp_broad ], na.rm = TRUE ) / sum( assets, na.rm = TRUE ),
                broad_share_grants = sum( grants_paid[ corp_broad ], na.rm = TRUE ) / sum( grants_paid, na.rm = TRUE ) ), keyby = year ]
cat( "\n-- national corporate shares of private-foundation assets, grants and counts --\n" ); print( r2r( nat, 3 ) )
fwrite( nat, file.path( DOUT, "corphq_corpfdn_national.csv" ) )

cy <- pf[ !is.na( geoid ), .( pfc_assets = sum( assets[ corp ], na.rm = TRUE ), pfo_assets = sum( assets[ !corp ], na.rm = TRUE ),
                              pfc_grants = sum( grants_paid[ corp ], na.rm = TRUE ), pfo_grants = sum( grants_paid[ !corp ], na.rm = TRUE ),
                              n_pfc = sum( corp ) ), by = .( geoid, year ) ]
cy <- harmonize_counties( cy, counts = c( "pfc_assets", "pfo_assets", "pfc_grants", "pfo_grants", "n_pfc" ) )
spn <- fread( file.path( OUT$geo, "county_spine.csv" ), colClasses = "character" )[ , .( geoid, cbsa ) ]
cfd <- merge( cy, spn, by = "geoid" )[ cbsa != "", lapply( .SD, sum ), by = .( cbsa_c = cbsa, year ), .SDcols = -c( "geoid", "cbsa" ) ]
rm( pf, loc, j, bmfn ); gc()

## ============================================================================
## data
## ============================================================================
p <- load_panel()[ cbsa_type == "metro" & year %in% YRS ]
p[ , cbsa_c := as.character( cbsa ) ]
if ( !"hq_float" %in% names( p ) ) {        # panel built before step 28 A6: take it from the step output
  fl <- fread( file.path( OUT$cov, "cbsa", "cbsa_corphq.csv" ), select = c( "cbsa", "year", "hq_float" ), colClasses = list( character = "cbsa" ) )
  p <- merge( p, fl[ , .( cbsa_c = cbsa, year, hq_float ) ], by = c( "cbsa_c", "year" ), all.x = TRUE )
}
p <- merge( p, cfd, by = c( "cbsa_c", "year" ), all.x = TRUE )
setorder( p, cbsa, year )
sam_y <- function( y ) { y <- ifelse( y > 0, y, NA_real_ ); resid_logP( log( y ), p$logP, p$year ) }
sam_x <- function( x ) { ok <- is.finite( x ) & p$population > 0; z <- rep( NA_real_, length( x ) )
                         z[ ok ] <- flog( x[ ok ], p$population[ ok ] ); resid_logP( z, p$logP, p$year ) }
p[ , n_grass := n_bmf_c3pc - n_filer_c3 ]
p[ , `:=`( y_filer = sam_y( n_filer_c3 ), y_grass = sam_y( n_grass ), y_spend = sam_y( exp_c3_nohu ) ) ]
p[ , rel_frac := 1 - rel_hhi ]
p[ , `:=`( s_pf_assets = sam_x( pf_assets ), s_gov_earn = sam_x( gov_earn_sl ), s_medicaid = sam_x( tr_medicaid ),
           s_hist = sam_x( hist_pre1970 ) ) ]
p[ , `:=`( h_cbp100 = sam_x( cbp_hq_est100 ), h_large = sam_x( hq_pub_large ), h_pub = sam_x( hq_pub ),
           h_float = sam_x( hq_float ) ) ]
## foundation split (years with foundation data: 2011-15, 2019-22)
p[ , `:=`( s_pfc_assets = sam_x( pfc_assets ), s_pfo_assets = sam_x( pfo_assets ),
           s_pfc_grants = sam_x( pfc_grants ), s_pfo_grants = sam_x( pfo_grants ), s_pf_grants = sam_x( pf_grants ) ) ]
D <- p[ complete.cases( p[ , c( LEAN, names( HQ ), names( OUTC ) ), with = FALSE ] ) ]
log_msg( "common sample: ", nrow( D ), " metro-years, ", uniqueN( D$cbsa ), " metros" )

## ---- engine (as in 109) -------------------------------------------------------------------------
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
fit3 <- function( data, y, xs, idents = c( "cs", "pooled", "within" ) ) rbindlist( lapply( idents, function( id ) {
  dd <- if ( id == "cs" ) data[ year == CS_YEAR ] else data
  fit_one( dd, y, xs, id )[ , ident := id ] } ) )
cell <- function( pr, p ) sprintf( "%.2f%s", pr, fifelse( p < .01, "**", fifelse( p < .05, "*", "" ) ) )

## ============================================================================
## E. firm value vs counts
## ============================================================================
cat( "\n== E1. correlations among HQ measures (SAMI), between metros (2022) and within (metro-demeaned) ==\n" )
X <- D[ year == CS_YEAR, names( HQ ), with = FALSE ]
print( round( cor( X ), 2 ) )
W <- D[ , lapply( .SD, function( z ) z - mean( z ) ), by = cbsa, .SDcols = names( HQ ) ][ , -1 ]
print( round( cor( W ), 2 ) )
cat( "within-metro share of variance:", paste( names( HQ ), round( sapply( names( HQ ), function( v ) var( W[[ v ]] ) / var( D[[ v ]] ) ), 3 ) ), "\n" )
cat( "\nTop 12 metros by public float, 2022 ($bn, nominal):\n" )
print( p[ year == CS_YEAR ][ order( -hq_float ) ][ 1:12, .( cbsa_title, float_bn = round( hq_float / 1e3 ), hq_pub, hq_pub_large,
                                                           float_per_cap = round( 1e6 * hq_float / population ) ) ] )

base <- rbindlist( lapply( names( OUTC ), function( y ) fit3( D, y, LEAN )[ , outcome := y ] ) )
add <- rbindlist( lapply( names( HQ ), function( h ) rbindlist( lapply( names( OUTC ), function( y )
  fit3( D, y, c( LEAN, h ) )[ , `:=`( outcome = y, model = h ) ] ) ) ) )
sm <- merge( add[ term == model ], unique( base[ , .( outcome, ident, r2_base = r2 ) ] ), by = c( "outcome", "ident" ) )
sm[ , d_r2 := r2 - r2_base ]
both <- rbindlist( lapply( setdiff( names( HQ ), "h_float" ), function( h ) rbindlist( lapply( names( OUTC ), function( y )
  fit3( D, y, c( LEAN, "h_float", h ) )[ term %in% c( "h_float", h ) ][ , `:=`( outcome = y, model = paste0( "h_float+", h ) ) ] ) ) ) )
fwrite( rbind( sm, both, fill = TRUE ), file.path( DOUT, "corphq_value_addone.csv" ) )
cat( "\n== E2. add-one to the lean model: partial r of the HQ measure (** p<.01, * p<.05) ==\n" )
sm[ , c := cell( pr, p ) ]
print( dcast( sm, model ~ outcome + ident, value.var = "c" )[ match( names( HQ ), model ) ] )
cat( "\n-- delta R2 --\n" ); print( r2r( dcast( sm, model ~ outcome + ident, value.var = "d_r2" )[ match( names( HQ ), model ) ], 3 ) )
cat( "\n-- float and a count together: partial r of each --\n" )
both[ , c := cell( pr, p ) ]
print( dcast( both, model + term ~ outcome + ident, value.var = "c" ) )

## E3. growth 2012-2022: change in the outcome SAMI, and log growth of real spending,
## on the 2012 HQ measure, the 2012 outcome level and the 2012 lean covariates
a <- D[ year == 2012 ]; z <- D[ year == 2022, .( cbsa, y_filer_22 = y_filer, y_grass_22 = y_grass, y_spend_22 = y_spend,
                                               lspend_22 = log( exp_c3_nohu ), lfiler_22 = log( n_filer_c3 ),
                                               h_float_22 = h_float, h_pub_22 = h_pub, h_large_22 = h_large, h_cbp100_22 = h_cbp100 ) ]
a <- merge( a, z, by = "cbsa" )
a[ , `:=`( g_spend = lspend_22 - log( exp_c3_nohu ), g_filer = lfiler_22 - log( n_filer_c3 ), l_spend = log( exp_c3_nohu ), l_filer = log( n_filer_c3 ) ) ]
GROW <- list( y_spend = c( "y_spend_22", "y_spend", "spending SAMI change" ), y_filer = c( "y_filer_22", "y_filer", "filers SAMI change" ),
              y_grass = c( "y_grass_22", "y_grass", "grassroots SAMI change" ),
              g_spend = c( NA, "l_spend", "log growth, real spending" ), g_filer = c( NA, "l_filer", "log growth, filers" ) )
res <- list()
for ( g in names( GROW ) ) for ( v in c( "none", names( HQ ) ) ) {
  gg <- GROW[[ g ]]
  dd <- copy( a )
  dd[ , dy := if ( is.na( gg[ 1 ] ) ) get( g ) else get( gg[ 1 ] ) - get( gg[ 2 ] ) ]
  xs <- c( LEAN, gg[ 2 ], if ( v != "none" ) v )
  dd <- dd[ complete.cases( dd[ , c( "dy", "logP", LEAN, gg[ 2 ], names( HQ ) ), with = FALSE ] ) ]
  for ( x in xs ) set( dd, j = x, value = dd[[ x ]] / sd( dd[[ x ]] ) )
  r <- feols( as.formula( paste( "dy ~", paste( xs, collapse = " + " ), "+ logP" ) ), dd, vcov = "hetero" )
  ct <- coeftable( r ); df <- nobs( r ) - length( xs ) - 2; tm <- if ( v == "none" ) gg[ 2 ] else v
  res[[ length( res ) + 1 ]] <- data.table( outcome = gg[ 3 ], var = v, est = ct[ tm, 1 ], t = ct[ tm, 3 ], p = ct[ tm, 4 ],
                                            pr = prt( ct[ tm, 3 ], df ), n = nobs( r ), r2 = as.numeric( r2( r, "r2" ) ) )
}
## long difference: change in HQ 2012-22 on change in the outcome (within-metro, over ten years)
for ( g in c( "y_spend", "y_filer", "y_grass" ) ) for ( v in names( HQ ) ) {
  dd <- copy( a ); dd[ , dy := get( paste0( g, "_22" ) ) - get( g ) ]; dd[ , dh := get( paste0( v, "_22" ) ) - get( v ) ]
  dd <- dd[ is.finite( dy ) & is.finite( dh ) ]
  r <- feols( dy ~ dh + logP, dd, vcov = "hetero" ); ct <- coeftable( r )
  res[[ length( res ) + 1 ]] <- data.table( outcome = paste( GROW[[ g ]][ 3 ], "(long difference)" ), var = v, est = ct[ "dh", 1 ],
                                            t = ct[ "dh", 3 ], p = ct[ "dh", 4 ], pr = prt( ct[ "dh", 3 ], nobs( r ) - 3 ), n = nobs( r ),
                                            r2 = as.numeric( r2( r, "r2" ) ) )
}
ch <- rbindlist( res )
fwrite( ch, file.path( DOUT, "corphq_value_growth.csv" ) )
cat( "\n== E3. growth 2012-2022: partial r of the 2012 HQ measure (long difference: of the 2012-22 HQ change) ==\n" )
ch[ , c := cell( pr, p ) ]
print( dcast( ch[ var != "none" ], outcome ~ var, value.var = "c" )[ , c( "outcome", names( HQ ) ), with = FALSE ] )
cat( "\n-- baseline R2 of the growth models (lean + 2012 level) --\n" ); print( r2r( ch[ var == "none", .( outcome, r2, n ) ], 3 ) )

## ============================================================================
## F. corporate vs other foundations
## ============================================================================
DF <- D[ year %in% c( 2011:2015, 2019:2022 ) ]
FV <- c( s_pfc_assets = "Corporate foundation assets", s_pfo_assets = "Other foundation assets",
         s_pfc_grants = "Corporate foundation grants", s_pfo_grants = "Other foundation grants" )
LEAN_NOPF <- setdiff( LEAN, "s_pf_assets" )
cat( "\n== F1. correlations, 2022 metros: HQ measures with corporate and other foundation money (SAMI) ==\n" )
print( round( cor( DF[ year == CS_YEAR, c( names( HQ ), names( FV ) ), with = FALSE ], use = "pairwise" )[ names( HQ ), names( FV ) ], 2 ) )
cat( "corporate share of foundation grants, metro median 2022:",
     round( DF[ year == CS_YEAR, median( pfc_grants / ( pfc_grants + pfo_grants ), na.rm = TRUE ) ], 3 ), "\n" )

f2 <- rbindlist( lapply( names( FV ), function( y ) rbindlist( lapply( names( HQ ), function( h )
  fit3( DF, y, c( LEAN_NOPF, h ) )[ term == h ][ , `:=`( outcome = y, hq = h ) ] ) ) ) )
fwrite( f2, file.path( DOUT, "corphq_corpfdn_hq.csv" ) )
cat( "\n== F2. does HQ predict corporate vs other foundation money? partial r of HQ, lean minus foundation assets ==\n" )
f2[ , c := cell( pr, p ) ]
print( dcast( f2, outcome + hq ~ ident, value.var = "c" ) )

## F3. split the lean foundation term into corporate and other, and add corporate grants as a mediator
SPLIT <- c( LEAN_NOPF, "s_pfc_assets", "s_pfo_assets" )
f3 <- rbindlist( lapply( names( OUTC ), function( y ) rbind(
  fit3( DF, y, c( LEAN, "h_cbp100" ) )[ , model := "lean + CBP100" ],
  fit3( DF, y, c( SPLIT, "h_cbp100" ) )[ , model := "split assets + CBP100" ],
  fit3( DF, y, c( LEAN, "h_cbp100", "s_pfc_grants" ) )[ , model := "lean + CBP100 + corp grants" ],
  fit3( DF, y, c( LEAN, "h_cbp100", "s_pfo_grants" ) )[ , model := "lean + CBP100 + other grants" ],
  fit3( DF, y, c( LEAN, "h_float" ) )[ , model := "lean + float" ],
  fit3( DF, y, c( LEAN, "h_float", "s_pfc_grants" ) )[ , model := "lean + float + corp grants" ] )[ , outcome := y ] ) )
fwrite( f3, file.path( DOUT, "corphq_corpfdn_mediation.csv" ) )
f3[ , c := cell( pr, p ) ]
cat( "\n== F3. partial r of HQ and the foundation terms, by model ==\n" )
print( dcast( f3[ term %in% c( "h_cbp100", "h_float", "s_pf_assets", "s_pfc_assets", "s_pfo_assets", "s_pfc_grants", "s_pfo_grants" ) ],
              model + term ~ outcome + ident, value.var = "c" ) )

## ============================================================================
## H. which covariates absorb the HQ association? (added 2026-11-28)
## HQ alone (log P + HQ), HQ + one lean block, HQ + the lean set without one block, and HQ + the lean set.
## The foundation block is run three ways: total foundation assets (the lean term), non-corporate
## foundation assets only, and corporate foundation assets only, to test whether total foundation
## wealth absorbs HQ because it contains corporate money. Years with foundation data (DF).
## ============================================================================
fwrite( p[ , .( cbsa = cbsa_c, year, pfc_assets, pfo_assets, pfc_grants, pfo_grants, n_pfc ) ],
        file.path( DOUT, "corphq_corpfdn_metro.csv" ) )
BLK <- list( need = c( "poverty_rate", "pct_65plus" ), heterogeneity = c( "gini_m", "pct_nonwhite", "rel_frac", "age_sd" ),
             foundations = "s_pf_assets", foundations_noncorp = "s_pfo_assets", foundations_corp = "s_pfc_assets",
             education = "pct_ba", civic = "turnout", growth = "lag_g10", gov_direct = "s_gov_earn",
             gov_indirect = "s_medicaid", history = "s_hist" )
CORE_BLK <- setdiff( names( BLK ), c( "foundations_noncorp", "foundations_corp" ) )
hres <- list()
for ( h in c( "h_cbp100", "h_large", "h_float" ) ) for ( y in c( "y_filer", "y_spend" ) ) {
  add <- function( xs, m ) hres[[ length( hres ) + 1 ]] <<- fit3( DF, y, c( xs, h ), c( "cs", "pooled" ) )[ term == h ][ , `:=`( hq = h, outcome = y, model = m ) ]
  add( character( 0 ), "alone" )
  for ( b in names( BLK ) ) add( BLK[[ b ]], paste0( "+ ", b ) )
  for ( b in CORE_BLK ) add( setdiff( LEAN, BLK[[ b ]] ), paste0( "lean - ", b ) )
  add( LEAN, "lean" )
  add( c( setdiff( LEAN, "s_pf_assets" ), "s_pfo_assets" ), "lean, non-corporate foundations" )
  add( c( setdiff( LEAN, "s_pf_assets" ), "s_pfo_assets", "s_pfc_assets" ), "lean, foundations split" )
}
hres <- rbindlist( hres )
fwrite( hres, file.path( DOUT, "corphq_absorb.csv" ) )
hres[ , c := cell( pr, p ) ]
cat( "\n== H. partial r of HQ by model (cs / pooled) ==\n" )
ord <- unique( hres$model )
print( dcast( hres[ , model := factor( model, ord ) ], model ~ hq + outcome + ident, value.var = "c" ), nrows = 100 )
cat( "\n-- correlation of total and non-corporate foundation assets (SAMI), 2022:",
     round( D[ year == CS_YEAR, cor( s_pf_assets, s_pfo_assets, use = "complete" ) ], 3 ), "--\n" )
log_msg( "done" )
