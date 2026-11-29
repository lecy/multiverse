## 06b_npo_subsector.R
## Active 501(c)(3) filers and their spending by CBSA x year x NCCS subsector, 2000-2024: the
## outcomes of the subsector strata (D11; notes/subsector-fork-results.md). Moved here on
## 2026-11-29 from R/notes/108_subsector_fork.R part 1, whose p11_subsector_cbsa_year.csv it
## reproduces for 2000-2022 (and extends to 2024, as the frames do).
##
## Same rules as 06_npo_assemble.R:
##   splice    990/EZ: CORE 2000-2010 | SOI 2011-2019 | e-file 2020-2024
##   location  CORE (EIN-only): the EIN's nearest BMF snapshot, else its SOI / e-file geocode;
##             SOI and e-file: the geocode on the record
##   NTEE      invalid codes resolved with resolve_ntee() (most recent valid BMF code)
##   guard     a field over $200B set to NA
##   floor     max(revenue, expenses) >= $50k in 2010 dollars (PCE); spending in 2022 dollars
## Subsectors (NCCS 11 groups): ART, EDU (excl. universities), ENV, HEL (excl. hospitals), HMS,
## IFA, PSB, REL, MMB, HOS, UNI. NTEE code first; the e-file industry code only where the NTEE
## code is missing. Organizations with neither are "UNU" (unknown; <= 1.2% of filers), kept as
## rows so the groups add up to the sector, and left out of the strata.
## Checks: HMS reproduces the panel's n_filer_c3_hs / exp_c3_hs (06) in every year (stops if not
## within 1%), and the 12 groups add up to n_filer_c3.
##
## Output: data/analysis/subsector_cbsa_year.parquet  (long: cbsa, year, grp, n_filer_c3, exp_c3;
##         one row per CBSA x year x group with at least one filer; missing = zero)
##         data/diagnostics/subsector_unknown_share.csv

source( "R/lib/00_setup.R" )
suppressPackageStartupMessages( library( arrow ) )

need <- function( f ) {
  if ( !file.exists( f ) ) stop( "missing input ", f, " (see the run order in pipeline.csv)" )
  f
}
rd <- function( f ) as.data.table( read_parquet( need( file.path( OUT$npo, f ) ) ) )
YEARS <- 2000:2024
GRP <- c( "ART", "EDU", "ENV", "HEL", "HMS", "IFA", "PSB", "REL", "MMB", "HOS", "UNI" )

pce  <- fread( need( file.path( OUT$diag, "pce_deflator.csv" ) ) )     # written by 06
core <- rd( "orgyear_core.parquet" )[ year %in% 2000:2010 & subsec_group == "c3" ]
soi  <- rd( "orgyear_soi.parquet" )[ year %in% 2011:2023 ]
ef   <- rd( "orgyear_efile.parquet" )[ year %in% 2020:2024 ]

## locate CORE records (EIN-only) through the BMF snapshots, as in 06
loc <- fread( need( file.path( OUT$npo, "ein_location_bmf.csv.gz" ) ),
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

keep <- c( "ein", "year", "rev", "exp", "assets", "ntee3", "ind", "geoid" )
stack <- list( core[ year <= 2010 ], soi[ year %in% 2011:2019 & subsec_group == "c3" ],
               ef[ year %in% 2020:2024 & subsec_group == "c3" ] )
for ( d in stack ) for ( v in setdiff( keep, names( d ) ) ) d[ , ( v ) := NA ]
org <- rbindlist( lapply( stack, function( d ) d[ , ..keep ] ) )[ !is.na( geoid ) ]
rm( core, soi, ef, stack, loc, cur ); gc()
org[ , ntee3 := toupper( ntee3 ) ]
st <- resolve_ntee( org, "ein", "ntee3" ); rm( st )

BIG <- 2e11                                                          # data-error guard, as in 06
for ( v in c( "rev", "exp", "assets" ) ) set( org, i = which( abs( org[[ v ]] ) > BIG ), j = v, value = NA_real_ )

org <- merge( org, pce[ , .( year, to2022, floor_nom ) ], by = "year" )
org <- org[ !is.na( pmax( rev, exp, na.rm = TRUE ) ) & pmax( rev, exp, na.rm = TRUE ) >= floor_nom ]

map_ntee <- function( n ) { a <- substr( n, 1, 1 )
  fcase( n %in% NTEE_UNIV, "UNI", n %in% NTEE_HOSP, "HOS", a == "A", "ART", a == "B", "EDU",
         a %in% c( "C", "D" ), "ENV", a %in% c( "E", "F", "G", "H" ), "HEL", a %in% LETTERS[ 9:16 ], "HMS",
         a == "Q", "IFA", a %in% LETTERS[ 18:23 ], "PSB", a == "X", "REL", a == "Y", "MMB", default = "UNU" ) }
org[ , grp := map_ntee( ntee3 ) ]
org[ grp == "UNU" & !is.na( ind ) & ind %in% GRP, grp := ind ]

unk <- org[ , .( filers = .N, unknown_share = mean( grp == "UNU" ) ), keyby = year ]
fwrite( unk, file.path( OUT$diag, "subsector_unknown_share.csv" ) )
log_msg( "unknown NTEE share: ", paste( range( round( unk$unknown_share, 4 ) ), collapse = " to " ) )

sp <- fread( need( file.path( OUT$geo, "county_spine.csv" ) ), colClasses = list( character = c( "geoid", "cbsa" ) ) )
org <- merge( org, sp[ !is.na( cbsa ) & cbsa != "", .( geoid, cbsa ) ], by = "geoid" )
sub <- org[ , .( n_filer_c3 = .N, exp_c3 = sum( pmax( exp, 0, na.rm = TRUE ) * to2022 ) ), keyby = .( cbsa, year, grp ) ]

## checks against the CBSA panel of 06
pan <- fread( need( file.path( OUT$npo, "npo_cbsa_year.csv" ) ), colClasses = list( character = "cbsa" ) )
ck <- merge( sub[ , .( all = sum( n_filer_c3 ), hs = sum( n_filer_c3[ grp == "HMS" ] ), exp_hs = sum( exp_c3[ grp == "HMS" ] ) ), keyby = year ],
             pan[ year %in% YEARS, .( n_filer_c3 = sum( n_filer_c3, na.rm = TRUE ), n_hs = sum( n_filer_c3_hs, na.rm = TRUE ),
                                      e_hs = sum( exp_c3_hs, na.rm = TRUE ) ), keyby = year ], by = "year" )
ck[ , `:=`( r_all = all / n_filer_c3, r_hs = hs / n_hs, r_exp_hs = exp_hs / e_hs ) ]
print( ck[ , .( year, r_all = round( r_all, 4 ), r_hs = round( r_hs, 4 ), r_exp_hs = round( r_exp_hs, 4 ) ) ] )
if ( any( abs( ck$r_hs - 1 ) > .01 | abs( ck$r_exp_hs - 1 ) > .01 ) ) stop( "human services does not reproduce the panel's *_hs series" )

dir.create( file.path( BUILD, "data", "analysis" ), showWarnings = FALSE )
f <- file.path( BUILD, "data", "analysis", "subsector_cbsa_year.parquet" )
write_parquet( sub, f )
log_msg( "wrote ", f, ": ", nrow( sub ), " rows, ", uniqueN( sub$cbsa ), " CBSAs, ", paste( range( sub$year ), collapse = "-" ) )
