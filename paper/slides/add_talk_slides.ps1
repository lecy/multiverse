# add_talk_slides.ps1
# Adds a stripped-down "talk" version in front of each content slide of stylized-facts.pptx and hides
# the original in slide show (it stays in the file as the reference slide). Works on the hand-edited deck,
# not on build_stylized_facts_deck.ps1, so manual edits are kept.
# Talk template: tinted title band with a large title; 1-3 talking points per slide (big number or phrase,
# short label); supporting facts in small light-gray text (reminders for the speaker and for readers).
# Usage (Windows PowerShell, from multiverse/paper/slides):
#   powershell -File add_talk_slides.ps1 [-In stylized-facts.pptx] [-Out stylized-facts.pptx] [-Only 10,8] [-Export <png folder>]
# Refuses to run on a deck that already has talk slides (tag TALK).
param( [string]$In = "", [string]$Out = "", [string]$Only = "", [string]$Export = "" )
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if ( -not $In ) { $In = Join-Path $here "stylized-facts.pptx" }
if ( -not $Out ) { $Out = $In }

# ---- palette (same as the other decks) -------------------------------------------------------------
$DARK = "1D2939"; $INK = "1F2933"; $MUTED = "5F6B7A"; $FAINT = "8A94A3"; $SOFT = "A3ACB9"
$ORANGE = "EB6834"; $BLUE = "2A78D6"; $GREEN = "1BAF7A"; $BAND = "EEF2F7"; $WARM = "FDF0EA"; $LIGHT = "C9D3DF"
$HEAD = "Cambria"; $BODY = "Calibri"; $TITLEF = "Segoe UI Black"     # titles and badge numbers

function C( [string]$h ) { [Convert]::ToInt32( $h.Substring( 0, 2 ), 16 ) + 256 * [Convert]::ToInt32( $h.Substring( 2, 2 ), 16 ) + 65536 * [Convert]::ToInt32( $h.Substring( 4, 2 ), 16 ) }
function T( $s, [string]$text, $l, $t, $w, $h, $size, [string]$color = $INK, $bold = $false, [string]$font = $BODY, [int]$align = 1, $italic = $false, [string]$name = "", [int]$anchor = 1, $fit = $false ) {
  $sh = $s.Shapes.AddTextbox( 1, $l, $t, $w, $h )
  $tf = $sh.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0
  $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0
  $tr = $tf.TextRange; $tr.Text = $text
  $tr.Font.Name = $font; $tr.Font.Size = $size; $tr.Font.Bold = $( if ( $bold ) { -1 } else { 0 } ); $tr.Font.Italic = $( if ( $italic ) { -1 } else { 0 } )
  $tr.Font.Color.RGB = ( C $color ); $tr.ParagraphFormat.Alignment = $align
  if ( $fit ) { $sh.TextFrame2.AutoSize = 1 } else { $sh.TextFrame2.AutoSize = 0; $sh.Height = $h }
  $sh.TextFrame2.VerticalAnchor = $anchor
  if ( $name ) { $sh.Name = $name }
  $sh
}
function Box( $s, $l, $t, $w, $h, [string]$fill, [int]$type = 5, [string]$name = "" ) {
  $b = $s.Shapes.AddShape( $type, $l, $t, $w, $h ); $b.Fill.ForeColor.RGB = ( C $fill ); $b.Line.Visible = 0
  if ( $type -eq 5 ) { $b.Adjustments.Item( 1 ) = 0.06 }
  if ( $name ) { $b.Name = $name }
  $b
}
function Badge( $s, [string]$n, $l, $t, $d, [string]$fill = $DARK ) {
  $o = $s.Shapes.AddShape( 9, $l, $t, $d, $d ); $o.Fill.ForeColor.RGB = ( C $fill ); $o.Line.Visible = 0; $o.Name = "Badge $n"
  $tf = $o.TextFrame; $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0; $tf.VerticalAnchor = 3
  $tr = $tf.TextRange; $tr.Text = $n; $tr.Font.Name = $TITLEF; $tr.Font.Size = [int]( $d * 0.46 ); $tr.Font.Bold = 0
  $tr.Font.Color.RGB = ( C "FFFFFF" ); $tr.ParagraphFormat.Alignment = 2
  $o
}
# title band: full-width tint behind a large title; the badge sits on the band
function Head( $s, [string]$badge, [string]$title, [string]$bg = $BAND, [string]$tc = $DARK ) {
  $b = Box $s 0 0 960 104 $bg 1 "Title band"; $b.ZOrder( 1 )
  $x = 40
  if ( $badge ) { Badge $s $badge 40 22 60 | Out-Null; $x = 120 }
  $size = [math]::Max( 24, [math]::Min( 40, [math]::Floor( ( 920 - $x ) / ( 0.56 * $title.Length ) ) ) )
  T $s $title $x 4 ( 920 - $x ) 96 $size $tc $false $TITLEF 1 $false "Title" 3 | Out-Null
}
# talking point: big number or phrase, a short label, optional small context; returns the bottom edge
function Pt( $s, [string]$big, [string]$label, [string]$ctx, $l, $t, $w, [string]$color = $BLUE, $bs = 50, $ls = 22 ) {
  $a = T $s $big $l $t $w 10 $bs $color $true $HEAD 1 $false "Point" 1 $true
  $b = T $s $label $l ( $a.Top + $a.Height + 2 ) $w 10 $ls $INK $false $BODY 1 $false "Point label" 1 $true
  $y = $b.Top + $b.Height
  if ( $ctx ) { $c = T $s $ctx $l ( $y + 6 ) $w 10 12 $SOFT $false $BODY 1 $false "Context" 1 $true; $y = $c.Top + $c.Height }
  $y
}
function Ctx( $s, [string]$text, $l, $t, $w, $size = 12 ) { T $s $text $l $t $w 10 $size $SOFT $false $BODY 1 $false "Context" 1 $true }
# takeaway line in the warm box
function Take( $s, [string]$text, $t, $l = 40, $w = 880, $size = 24 ) {
  $bx = Box $s $l $t $w 60 $WARM 5 "Takeaway box"
  $x = T $s $text ( $l + 24 ) ( $t + 12 ) ( $w - 48 ) 10 $size $DARK $false $HEAD 1 $true "Takeaway" 1 $true
  $bx.Height = [single]( @( $x )[ -1 ].Height + 24 )
}
function Fit( $sh, $l, $t, $maxW, $maxH, [switch]$Top ) {
  $sh.LockAspectRatio = -1; $sh.Width = [single]$maxW
  if ( $sh.Height -gt $maxH ) { $sh.Height = [single]$maxH }
  $sh.Left = [single]( $l + ( $maxW - $sh.Width ) / 2 )
  $sh.Top = [single]$( if ( $Top ) { $t } else { $t + ( $maxH - $sh.Height ) / 2 } )
}
# duplicate the original, put the copy in front of it, hide the original in slide show, keep only what $keep accepts
function Talk( $orig, [scriptblock]$keep = { $false } ) {
  $d = $orig.Duplicate().Item( 1 )
  $d.MoveTo( $orig.SlideIndex )
  $orig.SlideShowTransition.Hidden = -1
  $d.Tags.Add( "TALK", "1" )
  foreach ( $g in @( $d.Shapes | Where-Object { $_.Type -eq 6 } ) ) { $g.Ungroup() | Out-Null }
  for ( $i = $d.Shapes.Count; $i -ge 1; $i-- ) { $sh = $d.Shapes.Item( $i ); if ( -not ( & $keep $sh ) ) { $sh.Delete() } }
  $d
}
function ShapeOf( $s, [string]$name ) { foreach ( $sh in $s.Shapes ) { if ( $sh.Name -eq $name ) { return $sh } } }
function FigOf( $s ) { ShapeOf $s "Figure" }

# ---- open ---------------------------------------------------------------------------------------------
$app = New-Object -ComObject PowerPoint.Application
$p = $app.Presentations.Open( ( Resolve-Path $In ).Path, 0, 0, 0 )
foreach ( $sl in $p.Slides ) { if ( $sl.Tags.Item( "TALK" ) -eq "1" ) { $p.Close(); $app.Quit(); throw "Deck already has talk slides: $In" } }
$S = @{}; for ( $i = 1; $i -le $p.Slides.Count; $i++ ) { $S[ $i ] = $p.Slides.Item( $i ) }
$OnlyN = @( $Only -split "[ ,]+" | Where-Object { $_ } | ForEach-Object { [int]$_ } )
function Want( [int]$i ) { ( $OnlyN.Count -eq 0 ) -or ( $OnlyN -contains $i ) }

# ---- slide 3: source timeline -------------------------------------------------------------------------
if ( Want 3 ) {
  $d = Talk $S[ 3 ] { param( $x ) $x.Name -in @( "Year tick", "Row label", "Source bar", "Splice line", "Splice label" ) }
  foreach ( $sh in $d.Shapes ) { $sh.Top = [single]( $sh.Top + 24 ) }
  Head $d "" "Four sources, one 2000–2024 panel"
  Pt $d "+13%  /  −9%" "filer counts at the 2011 and 2020 source changes" "Count rankings barely move across splices (Fact 7)" 40 404 420 $ORANGE 40 20 | Out-Null
  Pt $d "387" "metros; every organization placed in a 2023 county" "Also 925 metro and micro areas (OMB 2023). Population: Census estimates 2000–2025; dollars in 2022 dollars (PCE)." 500 404 420 $BLUE 40 20 | Out-Null
}

# ---- slide 4: four frames ---------------------------------------------------------------------------------
if ( Want 4 ) {
  $d = Talk $S[ 4 ]
  Head $d "" "Four frames, four questions"
  $fr = @( @( "1.42M", "Registered", "IRS BMF stock of 501(c)(3) public charities" ),
           @( "323K", "Filers", "990 / 990-EZ above `$50k (2010 `$); 23% of registered" ),
           @( "1.09M", "Grassroots", "registered minus filers: postcard filers, churches, subordinates" ),
           @( "`$2.9T", "Expenditures", "filer expenses (2022 `$); hospitals and universities are 51%" ) )
  for ( $k = 0; $k -lt 4; $k++ ) {
    $l = 40 + $k * 225
    Pt $d $fr[ $k ][ 0 ] $fr[ $k ][ 1 ] $fr[ $k ][ 2 ] $l 150 200 $( if ( $k -eq 3 ) { $DARK } else { $BLUE } ) 60 26 | Out-Null
  }
  Take $d "Each frame answers a different question and ranks metros differently" 330
  Ctx $d "National totals, 2022. In the 387 metros: 1.19 million registered and 288,000 filers in 2024. Default spending excludes hospitals and universities (`$1.45T)." 40 420 880 | Out-Null
}

# ---- slide 5: covariates ------------------------------------------------------------------------------------
if ( Want 5 ) {
  $d = Talk $S[ 5 ]
  Head $d "" "Thirteen covariates from ten public sources"
  Pt $d "13" "covariates, one per construct" "" 40 130 240 $BLUE 96 | Out-Null
  Pt $d "10" "public sources" "" 40 300 240 $DARK 72 | Out-Null
  $cons = "Need`rHeterogeneity`rWealth`rEducation`rSocial capital`rGrowth`rGovernment`rHistory"
  $items = "poverty rate · % 65+`rGini · % nonwhite · religious fract. · age SD`rfoundation assets`r% BA`rturnout`r10-year growth kernel`rS&L earnings (direct) · Medicaid (indirect)`rpre-1970 endowment"
  $a = T $d $cons 320 140 190 300 22 $DARK $true $HEAD 1 $false "Constructs"
  $b = T $d $items 510 140 420 300 22 $INK $false $BODY 1 $false "Covariates"
  foreach ( $z in $a, $b ) { $z.TextFrame.TextRange.ParagraphFormat.SpaceWithin = 1.0; $z.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 9 }
  Ctx $d "Census SAIPE, population estimates and ACS; RCMS; 990-PF; county election returns; BEA CAINC5 and CAINC35; IRS BMF. Totals enter in SAMI form (logged, floored, residualized on log population). Full detail: DATA-MANIFEST.md." 40 470 880 | Out-Null
}

# ---- slide 7: the seven facts -------------------------------------------------------------------------------
if ( Want 7 ) {
  $d = Talk $S[ 7 ]
  Head $d "" "Seven regularities in metro nonprofit density"
  $f = @( "Counts scale with population; spending scales faster", "Density is nearly frozen", "Density runs on two clocks",
          "Registered charities are two populations", "Market share sets the level, not the pace", "Size drives collinearity", "Data hazards are patterned" )
  for ( $k = 0; $k -lt 7; $k++ ) {
    $col = $( if ( $k -lt 4 ) { 0 } else { 1 } ); $row = $( if ( $k -lt 4 ) { $k } else { $k - 4 } )
    $l = 40 + $col * 450; $t = 132 + $row * 96
    Badge $d "$( $k + 1 )" $l $t 48 $ORANGE | Out-Null
    T $d $f[ $k ] ( $l + 64 ) ( $t - 6 ) 370 60 22 $DARK $true $HEAD 1 $false "Fact" 3 | Out-Null
  }
}

# ---- slide 8: fact 1 ---------------------------------------------------------------------------------------
if ( Want 8 ) {
  $d = Talk $S[ 8 ]
  Head $d "1" "Counts scale with population; spending does not"
  Pt $d "0.99" "filer counts grow in proportion to population" "Scaling exponent, 387 metros; Poisson 1.00–1.02 at every unit" 40 140 400 $BLUE 72 | Out-Null
  Pt $d "1.29" "spending grows faster than population" "Excl. hospitals and universities: +95% per resident per tenfold population. County 1.46 → CSA 1.23." 500 140 420 $ORANGE 72 | Out-Null
  Take $d "Per capita is safe for counts, not for spending" 330
  Ctx $d "Use log-log or SAMI forms (D4). Report β with its unit and estimator (bivariate 0.99 vs. conditional 0.88). Poisson when zeros are common." 40 420 880 | Out-Null
}

# ---- slide 9: fact 1 figure ---------------------------------------------------------------------------------
if ( Want 9 ) {
  $d = Talk $S[ 9 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 30 112 590 420
  Head $d "1" "Sector size scales with population"
  $y = Pt $d "−3%" "filers per capita, per tenfold population" "Size explains 0.1% of the variance" 650 140 280 $BLUE 60
  Pt $d "+95%" "spending per resident, per tenfold population" "Size explains 16% of the variance. SAMI vs. log per capita: r = .999 for filers, .92 for spending." 650 ( $y + 30 ) 280 $ORANGE 60 | Out-Null
}

# ---- slide 10: market share by region (the hand-built slide) -----------------------------------------------
if ( Want 10 ) {
  $d = Talk $S[ 10 ] { param( $x ) $x.Type -eq 13 }
  Fit $d.Shapes.Item( 1 ) 440 112 500 420
  Head $d "5" "Market share as carrying capacity"
  T $d "Jobs per resident, Northeast vs. South" 40 126 380 30 20 $MUTED $false $BODY 1 $false "Point" | Out-Null
  $y1 = Pt $d "2.4×" "nonprofit" "61 vs. 25 per 1,000" 40 160 190 $BLUE 60 24
  $y2 = Pt $d "1.05×" "for-profit" "308 vs. 294 per 1,000" 240 160 190 $FAINT 60 24
  Pt $d ".95" "a metro's share in 2013 predicts 2022: the gap is inherited" "Share explains 35% of filer-density variance (spending .38, grassroots .14); 363 metros, 2013–2022" 40 ( [math]::Max( $y1, $y2 ) + 40 ) 380 $ORANGE 60 | Out-Null
}

# ---- slide 11: fact 5 ---------------------------------------------------------------------------------------
if ( Want 11 ) {
  $d = Talk $S[ 11 ]
  Head $d "5" "Market share sets the level, not the pace"
  Pt $d ".35" "of filer-density variance explained by the nonprofit share of jobs" "Spending .38, grassroots .14; 363 metros, 2013–2022" 40 140 400 $BLUE 72 | Out-Null
  Pt $d "5.3 vs 0.4" "SD of share across metros vs. within a metro" "Percentage points. Share barely moves and does not predict which metros catch up." 500 140 420 $DARK 72 | Out-Null
  Take $d "Share is partly the outcome: a benchmark, not a control" 330
  Ctx $d "It includes hospitals and universities (D8). Read regional effects in levels as institutional history; in change models treat share as a fixed metro trait." 40 420 880 | Out-Null
}

# ---- slide 12: fact 5 figure --------------------------------------------------------------------------------
if ( Want 12 ) {
  $d = Talk $S[ 12 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 40 110 880 340
  Head $d "5" "Low share, low density: the Sunbelt sits low on both"
  T $d "A loose fit: at a 10% share, metros span the 5th to 95th percentile of filer density" 40 456 880 40 24 $DARK $false $HEAD 1 $true "Point" | Out-Null
  Ctx $d "Holding share fixed, a higher nonprofit/for-profit wage ratio goes with fewer, larger organizations. BLS QCEW, 363 metros, 2013–2022." 40 500 880 | Out-Null
}

# ---- slide 13: rank stability (hand-built talk slide) ----------------------------------------------------------
if ( Want 13 ) {
  $d = Talk $S[ 13 ] { param( $x ) ( $x.Name -in @( "Figure", "Stat number", "Takeaways" ) ) -or ( $x.Name -eq "Title" -and $x.Top -gt 100 ) }
  foreach ( $sh in $d.Shapes ) { if ( $sh.Name -ne "Figure" -and $sh.Name -ne "Takeaways" ) { $sh.Top = [single]( $sh.Top + 14 ) } }
  Fit ( FigOf $d ) 30 110 410 424 -Top
  $tk = ShapeOf $d "Takeaways"
  $tk.Left = 700; $tk.Top = 140; $tk.Width = 230
  $tr = $tk.TextFrame.TextRange; $tr.Font.Size = 12; $tr.Font.Color.RGB = ( C $SOFT ); $tr.ParagraphFormat.Bullet.Visible = 0; $tr.ParagraphFormat.SpaceAfter = 6
  $tk.TextFrame.Ruler.Levels.Item( 1 ).LeftMargin = 0
  Head $d "2" "Density rank is stable over time"
}

# ---- slide 14: fact 2 ---------------------------------------------------------------------------------------
if ( Want 14 ) {
  $d = Talk $S[ 14 ]
  Head $d "2" "Density is nearly frozen"
  Pt $d ".94" "correlation of filer density, 2000 vs. 2024" "SAMI; more persistent than metro GDP (.78)" 40 140 400 $BLUE 72 | Out-Null
  Pt $d "~240 yrs" "half-life of convergence between metros" "The cross-metro SD was .40 in both 2000 and 2024" 500 140 420 $DARK 72 | Out-Null
  Take $d "97.5% of the variance is between metros" 330
  Ctx $d "Within-metro designs work with about 2.5% of the outcome's variance and mostly interpolated covariate change (D3). Cluster by metro; persistence makes history a confounder (D8)." 40 420 880 | Out-Null
}

# ---- slide 15: change since 2000 by growth quintile (figure only) -----------------------------------------------
if ( Want 15 ) {
  $d = Talk $S[ 15 ] { param( $x ) $x.Type -eq 13 }
  Fit $d.Shapes.Item( 1 ) 40 112 880 360
  Head $d "2" "Change since 2000, by population growth"
  T $d "Filer density stays within a few percent of its 2000 level in every growth quintile" 40 478 880 40 24 $DARK $false $HEAD 1 $true "Point" | Out-Null
}

# ---- slide 16: fact 3 ---------------------------------------------------------------------------------------
if ( Want 16 ) {
  $d = Talk $S[ 16 ]
  Head $d "3" "Density runs on two clocks"
  Pt $d "~5 yrs" "within a metro: catch-up after growth" "Half-life for filers; about 9 years for grassroots" 40 140 400 $BLUE 72 | Out-Null
  Pt $d "~35 yrs" "between metros: gaps left by past growth" "The fastest-growing fifth sits 25% below size-expected filer density in every year, 2000–2024" 500 140 420 $ORANGE 72 | Out-Null
  Take $d "The Sunbelt gap is a lag, not a trait" 330
  Ctx $d "Annual within-metro models estimate short-run adjustment. For change, use 10+ year differences or a growth kernel (half-life 5–10 years); in levels, control for past growth or the pre-1970 endowment." 40 420 880 | Out-Null
}

# ---- slide 17: fact 3 figure --------------------------------------------------------------------------------
if ( Want 17 ) {
  $d = Talk $S[ 17 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 40 112 880 320
  Head $d "3" "After growth, filers close the gap in about eight years"
  $pts = @( @( "Growth", "filers catch up by year 8, grassroots by year 12", $BLUE ), @( "No change", "no lag at all", $FAINT ), @( "Decline", "organizations stay, then grassroots shed the excess", $ORANGE ) )
  for ( $k = 0; $k -lt 3; $k++ ) { Pt $d $pts[ $k ][ 0 ] $pts[ $k ][ 1 ] "" ( 40 + $k * 300 ) 440 280 $pts[ $k ][ 2 ] 26 18 | Out-Null }
}

# ---- slide 18: fact 4 ---------------------------------------------------------------------------------------
if ( Want 18 ) {
  $d = Talk $S[ 18 ]
  Head $d "4" "Registered charities are two populations"
  Pt $d "3 in 4" "registered charities are grassroots" "72–80% of the registered stock. Filer and grassroots density correlate .65–.73; both scale at about 1.0." 40 140 300 $ORANGE 66 | Out-Null
  Pt $d "Filers" "follow the local economy" "Persistence .94 at 20 years; catch-up ~5 years; a 10% income loss costs ~1.5%; market share R² .35" 380 150 260 $BLUE 34 | Out-Null
  Pt $d "Grassroots" "follow demography and history" "Persistence .78; catch-up ~9 years; deficits converge (−.23 per decade); income loss ~0; share R² .14" 660 150 260 $ORANGE 34 | Out-Null
  Take $d "Analyze them separately: pooled, their responses cancel" 330
}

# ---- slide 19: fact 4 figure --------------------------------------------------------------------------------
if ( Want 19 ) {
  $d = Talk $S[ 19 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 40 110 880 300
  Head $d "4" "Grassroots drive the growth in registrations"
  Pt $d "×2.1" "registered stock, 2000–2024" "563,000 → 1.19 million" 120 420 320 $ORANGE 40 20 | Out-Null
  Pt $d "+82%" "filers above the floor" "158,000 → 288,000. Share filing drifted from 28% to 24% (20% in 2020)." 520 420 360 $BLUE 40 20 | Out-Null
}

# ---- slide 20: fact 6 ---------------------------------------------------------------------------------------
if ( Want 20 ) {
  $d = Talk $S[ 20 ]
  Head $d "6" "Size is the main source of collinearity"
  Pt $d ".89–.97" "correlation of size-scaled covariates with log population" "Logged government earnings, contributions, foundation assets" 40 140 400 $DARK 66 | Out-Null
  Pt $d "13.0 → 2.2" "VIF of the same model, log-log vs. SAMI form" "Government earnings vs. the largest VIF in the all-SAMI model. A SAMI outcome with an unadjusted covariate keeps 12% of its effect." 500 140 420 $BLUE 66 | Out-Null
  Take $d "Handle size once: residualize on log P, or keep log P on the right" 330
  Ctx $d "Never pair a size-adjusted outcome with raw or logged size-scaled covariates (D6). Diagnose collinearity in SAMI form." 470 420 450 | Out-Null
}

# ---- slide 21: fact 6 table -----------------------------------------------------------------------------------
if ( Want 21 ) {
  $d = Talk $S[ 21 ]
  Head $d "6" "Mishandling size can flip a sign"
  T $d "S&L government earnings, partial r, 2022" 40 126 880 30 22 $MUTED $false $BODY 1 $false "Point" | Out-Null
  $pts = @( @( ".33", "correct: log population on the right", $BLUE ), @( "−.20", "SAMI outcome, unadjusted covariates", $ORANGE ), @( ".83", "no log population: a proxy for size", $ORANGE ) )
  for ( $k = 0; $k -lt 3; $k++ ) { Pt $d $pts[ $k ][ 0 ] $pts[ $k ][ 1 ] "" ( 40 + $k * 300 ) 170 270 $pts[ $k ][ 2 ] 72 | Out-Null }
  Take $d "The problem is size left in the covariates, not collinearity among theories" 350
  Ctx $d "% BA: .24 → .53 → −.06 in the same three models. Correct specifications agree exactly (Frisch–Waugh–Lovell)." 40 440 880 | Out-Null
}

# ---- slide 22: fact 7 ---------------------------------------------------------------------------------------
if ( Want 22 ) {
  $d = Talk $S[ 22 ]
  Head $d "7" "Data hazards are frequent and patterned"
  $pts = @( @( "+13%", "filers at the 2011 source change" ), @( "−9%", "filers in 2020, the first e-file year" ), @( "−22%", "itemized contributions at the 2018 tax law" ) )
  for ( $k = 0; $k -lt 3; $k++ ) { Pt $d $pts[ $k ][ 0 ] $pts[ $k ][ 1 ] "" ( 40 + $k * 300 ) 150 270 $ORANGE 72 | Out-Null }
  Take $d "Each hits specific years, measures or metros: predictable, so fixable" 350
  Ctx $d "Count rankings are stable (year-to-year r ≥ .985); spending rankings move at splices (.87 in 2011). Turnout observed in 28% of metro-years, % BA and Gini in 64%. Group exemptions (Memphis, Mankato), military towns and LDS congregations distort the registered stock." 40 440 880 | Out-Null
}

# ---- slide 23: fact 7 figure --------------------------------------------------------------------------------
if ( Want 23 ) {
  $d = Talk $S[ 23 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 30 110 520 424
  Head $d "7" "Most hazards hit specific years, measures or metros"
  $y = 140
  foreach ( $q in @( "Year fixed effects in every panel", "Flag tax year 2020 as low", "Floor totals before logging" ) ) {
    $x = T $d $q 600 $y 320 10 26 $DARK $true $HEAD 1 $false "Point" 1 $true; $y = $x.Top + $x.Height + 26
  }
  Ctx $d "Check any change across 2011 or 2020 against counts. Do not let contribution models span 2018. Exclude covariates built from nonprofit counts. Eagle Pass, TX sat 11 SD below the mean under log(1 + x)." 600 ( $y + 10 ) 320 | Out-Null
}

# ---- slide 25: one estimate, one path -----------------------------------------------------------------------
if ( Want 25 ) {
  $d = Talk $S[ 25 ]
  Head $d "" "One published estimate is one path through many"
  T $d "Published signs disagree: diversity, poverty and income flip sign across studies of the same metros" 40 136 880 70 24 $INK $false $BODY 1 $false "Point" | Out-Null
  Box $d 40 230 880 180 $DARK 5 "Question card" | Out-Null
  T $d "Are the disagreements about the world, or about the paths taken?" 80 230 800 180 36 "FFFFFF" $true $HEAD 1 $true "Question" 3 | Out-Null
  Ctx $d "Garden of forking paths (Gelman and Loken); extreme-bounds reporting (Leamer); multiverse (Steegen et al.) and specification curves (Simonsohn et al.); model influence (Young and Holsteen)." 40 440 880 | Out-Null
}

# ---- slide 26: three kinds of decisions -------------------------------------------------------------------
if ( Want 26 ) {
  $d = Talk $S[ 26 ]
  Head $d "" "Three kinds of decisions, three treatments"
  $kinds = @( @( "Estimand choice", "separate strata, argued from theory", "The options answer different questions. Outcome population, identification, unit." ),
              @( "Analyst discretion", "crossed as forks; report robustness", "Defensible alternatives for one question. Estimator, year, winsorizing, measure." ),
              @( "Avoidable error", "show its cost, then exclude", "One option is wrong for a known reason. Per capita when β ≠ 1, raw-dollar predictors, OLS with many zeros." ) )
  for ( $k = 0; $k -lt 3; $k++ ) {
    $l = 40 + $k * 300
    Badge $d "$( $k + 1 )" $l 140 52 $ORANGE | Out-Null
    Pt $d $kinds[ $k ][ 0 ] $kinds[ $k ][ 1 ] $kinds[ $k ][ 2 ] $l 210 270 $DARK 30 22 | Out-Null
  }
}

# ---- slide 27: the grid ------------------------------------------------------------------------------------
if ( Want 27 ) {
  $d = Talk $S[ 27 ]
  Head $d "" "432,432 specifications from four layers of choices"
  $steps = @( @( "387", "metros, 2000–2024" ), @( "12", "strata" ), @( "8", "forks in each" ), @( "24", "covariate sets" ) )
  for ( $k = 0; $k -lt 4; $k++ ) {
    $l = 40 + $k * 150
    Pt $d $steps[ $k ][ 0 ] $steps[ $k ][ 1 ] "" $l 150 130 $BLUE 48 20 | Out-Null
    if ( $k -lt 3 ) { T $d "×" ( $l + 118 ) 158 30 50 32 $SOFT $false $BODY 2 $false "Times" | Out-Null }
  }
  Box $d 650 130 270 140 $DARK 5 "Total card" | Out-Null
  T $d "432,432" 650 140 270 70 50 "FFFFFF" $true $HEAD 2 $false "Point" 3 | Out-Null
  T $d "specifications" 650 210 270 40 22 $LIGHT $false $BODY 2 $false "Point label" 1 | Out-Null
  Take $d "Every specification differs from a default twin in one named way" 330
  Ctx $d "Strata: counts or spending × hospitals and universities in or out × identification (cross-section, pooled panel, within-metro). Forks: outcome measure, DV form, predictor form, log P, unit, estimator, year, winsorizing. Covariate sets: default, drop one of 9 blocks, swap one of 14 measures. Grassroots refit all 39,312 registered-stock specifications." 40 430 880 | Out-Null
}

# ---- slide 28: partial r --------------------------------------------------------------------------------------
if ( Want 28 ) {
  $d = Talk $S[ 28 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 400 120 530 330
  Head $d "" "One metric across every specification: partial r"
  T $d "r = t / √(t² + df)" 40 140 340 60 34 $DARK $true $HEAD 1 $false "Formula" 3 | Out-Null
  Pt $d ".59 → .26" "% BA and filer density, alone vs. net of the other covariates" "" 40 240 340 $BLUE 50 20 | Out-Null
  Ctx $d "Scale-free across per capita, log and Poisson models; identical across algebraically equivalent specifications; t from robust or clustered SEs, df counted in metros. |r| ≈ .1 small, ≈ .3 moderate." 40 430 340 | Out-Null
}

# ---- slide 29: specification curve ----------------------------------------------------------------------------
if ( Want 29 ) {
  $d = Talk $S[ 29 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 30 110 470 424
  Head $d "" "Reading one covariate across the grid"
  $y = Pt $d "−.5 to +.25" "partial r of % nonwhite across 55,912 specifications" "Median −.02; 61% share its sign; 31% negative and significant, 8% positive and significant" 540 140 380 $ORANGE 48
  Pt $d "Outcome" "pulls hardest: filers at the negative end, registrations at the positive end" "Illustration from run v10 (six-covariate default; filers and registrations together)" 540 ( $y + 30 ) 380 $DARK 36 | Out-Null
}

# ---- slide 30: eta squared -----------------------------------------------------------------------------------
if ( Want 30 ) {
  $d = Talk $S[ 30 ] { param( $x ) $x.Name -eq "Figure" }
  Fit ( FigOf $d ) 40 112 880 290
  Head $d "" "Which decision moves a covariate: η²"
  Pt $d ".15" "estimator: a decision that matters" "OLS −.15 vs. state FE −.06" 40 410 400 $BLUE 44 20 | Out-Null
  Pt $d ".01" "winsorizing: does not" "Both option means sit on the overall mean. η² ≥ .06 counts as a decision that matters." 500 410 420 $FAINT 44 20 | Out-Null
}

# ---- slide 31: which decisions change verdicts ----------------------------------------------------------------
if ( Want 31 ) {
  $d = Talk $S[ 31 ]
  Head $d "" "Four decisions change conclusions; the usual checks do not"
  $big = @( @( "44%", "measure of the construct" ), @( "41%", "outcome population" ), @( "38%", "identification" ), @( "32%", "predictor form" ) )
  for ( $k = 0; $k -lt 4; $k++ ) {
    $t = 128 + $k * 78
    T $d $big[ $k ][ 0 ] 40 $t 130 64 44 $BLUE $true $HEAD 3 $false "Point" 3 | Out-Null
    T $d $big[ $k ][ 1 ] 190 $t 330 64 24 $INK $false $BODY 1 $false "Point label" 3 | Out-Null
  }
  Box $d 560 140 360 200 "F4F6F9" 5 "Checks card" | Out-Null
  Pt $d "9–17%" "year, winsorizing, log P on the right: the checks papers usually report" "" 584 160 312 $FAINT 50 22 | Out-Null
  Ctx $d "Share of matched specification pairs whose verdict (significantly positive, not significant, significantly negative) changes when only that decision changes; filers, averaged over the 13 covariates (grassroots and spending are similar). Hospitals and universities matter only for spending (23%)." 40 450 880 | Out-Null
}

# ---- slide 32: decision cards -----------------------------------------------------------------------------------
if ( Want 32 ) {
  $d = Talk $S[ 32 ]
  Head $d "" "Every decision gets a card, read on one yardstick"
  $parts = @( "Decision", "Options", "Mechanism", "Evidence", "Recommendation" )
  for ( $k = 0; $k -lt 5; $k++ ) {
    $l = 40 + $k * 180
    Badge $d "$( $k + 1 )" ( $l + 55 ) 140 50 $ORANGE | Out-Null
    T $d $parts[ $k ] ( $l - 6 ) 204 172 34 20 $DARK $true $HEAD 2 $false "Part" | Out-Null
  }
  Take $d "Yardstick: five benchmark covariates fixed before any card was written" 290
  Ctx $d "% BA, foundation assets, % nonwhite, turnout and poverty: each a theory the field tests and a different way results go wrong. Each card reports the median partial r per option, sign agreement, share significant and the decision's η² for filers, grassroots and expenditures." 40 390 880 | Out-Null
}

# ---- slide 33: closing ------------------------------------------------------------------------------------------
if ( Want 33 ) {
  $d = Talk $S[ 33 ]
  Head $d "" "What any density design has to do" "263345" "FFFFFF"
  $imp = @( @( "Handle size once", "SAMI-form covariates, or log P on the right (Facts 1, 6)" ),
            @( "Separate the populations", "Filers, grassroots and spending answer different questions (Facts 1, 4)" ),
            @( "Read within-metro estimates as short-run", "Little variance, mostly interpolated, half-closed in ~5 years (Facts 2, 3)" ),
            @( "Control for history in levels", "Growth kernel and pre-1970 endowment (Fact 3)" ),
            @( "Treat market share as a bound", "It is partly the outcome (Fact 5)" ),
            @( "Flag the data hazards", "Splice years, the 2018 tax law, interpolated covariates (Fact 7)" ) )
  for ( $k = 0; $k -lt 6; $k++ ) {
    $col = $k % 2; $row = [math]::Floor( $k / 2 ); $l = 40 + $col * 450; $t = 136 + $row * 120
    Badge $d "$( $k + 1 )" $l $t 46 $ORANGE | Out-Null
    $x = T $d $imp[ $k ][ 0 ] ( $l + 62 ) ( $t + 4 ) 360 10 24 "FFFFFF" $true $HEAD 1 $false "Point" 1 $true
    T $d $imp[ $k ][ 1 ] ( $l + 62 ) ( $x.Top + $x.Height + 4 ) 360 10 12 $FAINT $false $BODY 1 $false "Context" 1 $true | Out-Null
  }
}

# ---- save and export ----------------------------------------------------------------------------------------------
if ( [IO.Path]::GetFullPath( $Out ) -eq $p.FullName ) { $p.Save() } else { $p.SaveAs( [IO.Path]::GetFullPath( $Out ), 24 ) }
if ( $Export ) {
  New-Item -ItemType Directory -Force $Export | Out-Null
  foreach ( $sl in $p.Slides ) { $sl.Export( ( Join-Path $Export ( "s{0:D2}.png" -f $sl.SlideIndex ) ), "PNG", 1600, 900 ) }
}
$n = @( $p.Slides | Where-Object { $_.Tags.Item( "TALK" ) -eq "1" } ).Count
$p.Close(); $app.Quit()
"Saved ${Out}: $n talk slides"
