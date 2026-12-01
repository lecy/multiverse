# build_findings_deck_v2.ps1
# V2 (2026-11-29) of build_findings_deck.ps1: the same deck plus the subsector strata ("who responds", nine NCCS
# subsectors through the full principled grid; R/multiverse/113_hq_subsector_strata.R) and the corporate-HQ add-on
# block (notes/corporate-hq-measures.md). New figures: figs/strata_within_filers.png and strata_within_spending.png
# (make_strata_figures.R). Output: findings-v2.pptx; findings.pptx is left as it was.
# Findings deck drawn from the website's Parts 8-10: Findings (paper/05-findings.qmd, with the within-metro
# estimates of D3), Reconciling the literature (site/09-reconciliation.qmd) and Where the research goes
# (site/10-next.qmd). Built by driving PowerPoint (COM); talk-slide design of add_talk_slides.ps1 (title band,
# big talking points, small gray context), palette shared with the other decks.
# Usage (Windows PowerShell, from multiverse/paper/slides):  powershell -File build_findings_deck_v2.ps1 [-Export <png folder>]
# Output: findings-v2.pptx next to this script. Charts come from ./figs: results_within.png, results_stability.png and
# results_naive_rec.png (make_findings_figures.R), impact.png (make_deck_figures.R). Tables are transcribed from
# 05-findings.qmd, site/09-reconciliation.qmd (and site/data/within_results.csv) and site/10-next.qmd.
param( [string]$Export = "" )
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$fig  = Join-Path $here "figs"
$out  = Join-Path $here "findings-v2.pptx"

# ---- palette (shared with the other decks) -----------------------------------------------------------
$DARK = "1D2939"; $INK = "1F2933"; $MUTED = "5F6B7A"; $FAINT = "8A94A3"; $SOFT = "A3ACB9"
$ORANGE = "EB6834"; $BLUE = "2A78D6"; $BAND = "EEF2F7"; $TINT = "F1F4F8"; $WARM = "FDF0EA"; $LIGHT = "C9D3DF"; $RUST = "C2410C"
$AMBER = "9A6B00"; $PALEB = "DCEAFB"; $PALEO = "FCE3D8"; $PALEA = "FFF1CC"; $PALEG = "E9ECF0"
$HEAD = "Cambria"; $BODY = "Calibri"

function C( [string]$h ) { [Convert]::ToInt32( $h.Substring( 0, 2 ), 16 ) + 256 * [Convert]::ToInt32( $h.Substring( 2, 2 ), 16 ) + 65536 * [Convert]::ToInt32( $h.Substring( 4, 2 ), 16 ) }
function TF( $b ) { if ( $b ) { -1 } else { 0 } }

# text box; $fit = $true grows the box to the text (height is then a minimum)
function T( $s, [string]$text, $l, $t, $w, $h, $size, [string]$color = $INK, $bold = $false, [string]$font = $BODY, [int]$align = 1, $italic = $false, [string]$name = "", [int]$anchor = 1, $fit = $false ) {
  $sh = $s.Shapes.AddTextbox( 1, $l, $t, $w, $h )
  $tf = $sh.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0
  $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0
  $tr = $tf.TextRange; $tr.Text = $text
  $tr.Font.Name = $font; $tr.Font.Size = $size; $tr.Font.Bold = ( TF $bold ); $tr.Font.Italic = ( TF $italic )
  $tr.Font.Color.RGB = ( C $color ); $tr.ParagraphFormat.Alignment = $align
  if ( $fit ) { $sh.TextFrame2.AutoSize = 1 } else { $sh.TextFrame2.AutoSize = 0; $sh.Height = $h }
  $sh.TextFrame2.VerticalAnchor = $anchor
  if ( $name ) { $sh.Name = $name }
  $sh
}
function Bul( $s, [string[]]$items, $l, $t, $w, $h, $size = 16, [string]$color = $INK, [string]$name = "Bullets", [string]$bc = $ORANGE ) {
  $sh = T $s ( $items -join "`r" ) $l $t $w $h $size $color $false $BODY 1 $false $name
  $pf = $sh.TextFrame.TextRange.ParagraphFormat
  $pf.Bullet.Visible = -1; $pf.Bullet.Character = 8226; $pf.Bullet.Font.Color.RGB = ( C $bc ); $pf.SpaceAfter = 8
  $sh.TextFrame.Ruler.Levels.Item( 1 ).FirstMargin = 0; $sh.TextFrame.Ruler.Levels.Item( 1 ).LeftMargin = 16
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
  $tf = $o.TextFrame; $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0; $tf.VerticalAnchor = 3; $tf.WordWrap = 0
  $k = $( if ( $n.Length -ge 3 ) { 0.34 } elseif ( $n.Length -eq 2 ) { 0.42 } else { 0.5 } )
  $tr = $tf.TextRange; $tr.Text = $n; $tr.Font.Name = $HEAD; $tr.Font.Size = [int]( $d * $k ); $tr.Font.Bold = -1
  $tr.Font.Color.RGB = ( C "FFFFFF" ); $tr.ParagraphFormat.Alignment = 2
  $o
}
# title band: full-width tint behind a large title; the badge (part number) sits on the band
function Head( $s, [string]$badge, [string]$title ) {
  $b = Box $s 0 0 960 104 $BAND 1 "Title band"; $b.ZOrder( 1 )
  $x = 40
  if ( $badge ) { Badge $s $badge 40 22 60 | Out-Null; $x = 120 }
  $size = $( if ( $title.Length -gt 58 ) { 28 } elseif ( $title.Length -gt 46 ) { 32 } elseif ( $title.Length -gt 38 ) { 35 } else { 38 } )
  T $s $title $x 4 ( 920 - $x ) 96 $size $DARK $true $HEAD 1 $false "Title" 3 | Out-Null
}
# talking point: big number or phrase, a short label, optional small context; returns the bottom edge
function Pt( $s, [string]$big, [string]$label, [string]$ctx, $l, $t, $w, [string]$color = $BLUE, $bs = 44, $ls = 20, $cs = 13 ) {
  $a = T $s $big $l $t $w 10 $bs $color $true $HEAD 1 $false "Point" 1 $true
  $b = T $s $label $l ( $a.Top + $a.Height + 2 ) $w 10 $ls $INK $false $BODY 1 $false "Point label" 1 $true
  $y = $b.Top + $b.Height
  if ( $ctx ) { $c = T $s $ctx $l ( $y + 6 ) $w 10 $cs $FAINT $false $BODY 1 $false "Context" 1 $true; $y = $c.Top + $c.Height }
  $y
}
function Ctx( $s, [string]$text, $l, $t, $w, $size = 12 ) { T $s $text $l $t $w 10 $size $FAINT $false $BODY 1 $false "Context" 1 $true }
# takeaway line in the warm box
function Take( $s, [string]$text, $t, $l = 40, $w = 880, $size = 21 ) {
  $bx = Box $s $l $t $w 60 $WARM 5 "Takeaway box"
  $x = T $s $text ( $l + 24 ) ( $t + 12 ) ( $w - 48 ) 10 $size $DARK $false $HEAD 1 $true "Takeaway" 1 $true
  $bx.Height = [single]( $x.Height + 24 )
}
function Num( $s ) { T $s "$( $s.SlideIndex )" 880 512 40 14 10 $FAINT $false $BODY 3 $false "Slide number" | Out-Null }
function Notes( $s, [string]$txt ) { $s.NotesPage.Shapes.Placeholders.Item( 2 ).TextFrame.TextRange.Text = $txt }
function NewSlide( $pres, [string]$bg = "FFFFFF" ) {
  $s = $pres.Slides.Add( $pres.Slides.Count + 1, 12 )
  $s.FollowMasterBackground = 0; $s.Background.Fill.Solid(); $s.Background.Fill.ForeColor.RGB = ( C $bg )
  $s
}
function Divider( $pres, [string]$part, [string]$title, [string]$sub ) {
  $s = NewSlide $pres $DARK
  Badge $s $part 60 140 64 $ORANGE | Out-Null
  T $s $title 60 228 840 64 40 "FFFFFF" $true $HEAD 1 $false "Title" 3 | Out-Null
  T $s $sub 60 300 840 60 19 $LIGHT $false $HEAD 1 $true "Subtitle" | Out-Null
  $s
}
function Pic( $s, [string]$file, $l, $t, $maxW, $maxH, [string]$alt ) {
  $p = $s.Shapes.AddPicture( ( Join-Path $fig $file ), 0, -1, $l, $t, -1, -1 )
  $p.LockAspectRatio = -1; $p.Width = $maxW
  if ( $p.Height -gt $maxH ) { $p.Height = $maxH }
  $p.Left = $l + ( $maxW - $p.Width ) / 2; $p.Top = $t + ( $maxH - $p.Height ) / 2
  $p.AlternativeText = $alt; $p.Name = "Figure"
  $p
}
# table: dark header row, banded rows; first column bold and left-aligned unless $left lists more left columns
function Tbl( $s, $data, $l, $t, [double[]]$colW, $size = 13, $rowH = 22, [int[]]$left = @( 1 ) ) {
  $rows = $data.Count; $cols = $data[0].Count
  $sh = $s.Shapes.AddTable( $rows, $cols, $l, $t, ( $colW | Measure-Object -Sum ).Sum, $rows * $rowH ); $sh.Name = "Table"
  $tb = $sh.Table; $tb.ApplyStyle( "{2D5ABB26-0587-4C30-8999-92F81FD0307C}", $false )
  for ( $j = 1; $j -le $cols; $j++ ) { $tb.Columns.Item( $j ).Width = $colW[ $j - 1 ] }
  for ( $i = 1; $i -le $rows; $i++ ) {
    for ( $j = 1; $j -le $cols; $j++ ) {
      $cs = $tb.Cell( $i, $j ).Shape; $tf = $cs.TextFrame
      $tf.MarginLeft = 7; $tf.MarginRight = 7; $tf.MarginTop = 3; $tf.MarginBottom = 3; $tf.VerticalAnchor = 3
      $tr = $tf.TextRange; $tr.Text = [string]$data[ $i - 1 ][ $j - 1 ]; $tr.Font.Name = $BODY; $tr.Font.Size = $size
      $tr.ParagraphFormat.Alignment = $( if ( $left -contains $j ) { 1 } else { 2 } )
      $cs.Fill.Visible = -1; $cs.Fill.Solid()
      if ( $i -eq 1 ) { $cs.Fill.ForeColor.RGB = ( C $DARK ); $tr.Font.Color.RGB = ( C "FFFFFF" ); $tr.Font.Bold = -1 }
      else {
        $cs.Fill.ForeColor.RGB = ( C $( if ( $i % 2 -eq 0 ) { "FFFFFF" } else { $TINT } ) )
        $tr.Font.Color.RGB = ( C $INK ); $tr.Font.Bold = ( TF ( $j -eq 1 ) )
      }
    }
    $tb.Rows.Item( $i ).Height = $rowH
  }
  $sh
}
# colour one table cell by a result symbol (+, −, 0, ±) or a verdict word
function Mark( $tb, $i, $j, [string]$key ) {
  $map = @{ "+" = @( $PALEB, $BLUE ); "−" = @( $PALEO, $RUST ); "0" = @( $PALEG, $MUTED ); "±" = @( $PALEA, $AMBER )
            "Supported" = @( $PALEB, $BLUE ); "Not supported" = @( $PALEO, $RUST ); "Unsettled" = @( $PALEA, $AMBER ); "Multiverse only" = @( $PALEG, $MUTED ) }
  if ( -not $map.ContainsKey( $key ) ) { return }
  $cs = $tb.Cell( $i, $j ).Shape; $cs.Fill.ForeColor.RGB = ( C $map[ $key ][ 0 ] )
  $tr = $cs.TextFrame.TextRange; $tr.Font.Color.RGB = ( C $map[ $key ][ 1 ] ); $tr.Font.Bold = -1
  if ( $key.Length -eq 1 ) { $tr.Font.Size = 20 }
}
# card: tinted rounded box with a coloured header line and body text
function Card( $s, $l, $t, $w, $h, [string]$title, [string]$body, [string]$accent = $BLUE, [string]$chip = "", $ts = 18, $bs = 14 ) {
  Box $s $l $t $w $h $TINT 5 "Card" | Out-Null
  Box $s $l $t 6 $h $accent 1 "Card accent" | Out-Null
  $y = $t + 14
  $a = T $s $title ( $l + 22 ) $y ( $w - 40 ) 10 $ts $DARK $true $HEAD 1 $false "Card title" 1 $true
  $y = $a.Top + $a.Height + 4
  if ( $chip ) { $c = T $s $chip ( $l + 22 ) $y ( $w - 40 ) 10 13 $accent $true $BODY 1 $false "Card verdict" 1 $true; $y = $c.Top + $c.Height + 4 }
  $x = T $s $body ( $l + 22 ) ( $y + 4 ) ( $w - 40 ) 10 $bs $INK $false $BODY 1 $false "Card text" 1 $true
  if ( $body.Contains( "`r" ) ) {
    $pf = $x.TextFrame.TextRange.ParagraphFormat; $pf.SpaceAfter = 8
    $pf.Bullet.Visible = -1; $pf.Bullet.Character = 8226; $pf.Bullet.Font.Color.RGB = ( C $accent )
    $x.TextFrame.Ruler.Levels.Item( 1 ).FirstMargin = 0; $x.TextFrame.Ruler.Levels.Item( 1 ).LeftMargin = 16
  }
}

# ---- presentation ---------------------------------------------------------------------------------------------
$app = New-Object -ComObject PowerPoint.Application
$had = $app.Presentations.Count                                   # leave PowerPoint running if the user has decks open
$pres = $app.Presentations.Add( 0 )
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540
$pres.SlideMaster.Theme.ThemeFontScheme.MajorFont.Item( 1 ).Name = $HEAD
$pres.SlideMaster.Theme.ThemeFontScheme.MinorFont.Item( 1 ).Name = $BODY
$SEC = [ordered]@{}

# =============================================================================================================
# Title
# =============================================================================================================
$SEC[ "Title" ] = 1
$s = NewSlide $pres $DARK
T $s "What changes a nonprofit sector?" 60 96 840 70 46 "FFFFFF" $true $HEAD 1 $false "Title" 4 | Out-Null
T $s "Within-metro findings, how the multiverse reconciles the density literature, and where research goes next" 60 178 820 60 22 $LIGHT $false $HEAD 1 $true "Subtitle" | Out-Null
T $s "Jesse Lecy and Jeremy P. Thornton" 60 280 840 24 16 "FFFFFF" $false $BODY 1 $false "Authors" | Out-Null
T $s "Multiverse run v11: 432,432 specifications, plus 796,392 refit by subsector; 387 US metros, 2010–2022" 60 306 840 22 14 $LIGHT $false $BODY 1 $false "Data" | Out-Null
$parts = @( @( "8", "Findings" ), @( "9", "Reconciling the literature" ), @( "10", "Where research goes" ) )
for ( $k = 0; $k -lt 3; $k++ ) {
  $l = 60 + $k * 280
  Badge $s $parts[ $k ][ 0 ] $l 420 40 $ORANGE | Out-Null
  T $s $parts[ $k ][ 1 ] ( $l + 52 ) 420 220 40 16 "FFFFFF" $false $BODY 1 $false "Part" 3 | Out-Null
}
Notes $s "The deck follows Parts 8 to 10 of the project website: the findings of the multiverse (with the within-metro estimates in front), how they reconcile the density literature, and where the research goes next. All multiverse results are from run v11: 432,432 specifications of the 13-covariate model over 387 metros and 925 CBSAs. Filers, grassroots (registered public charities that do not file above the floor) and spending are reported separately."

$s = NewSlide $pres
Head $s "" "Three parts"
$cols3 = @(
  @( "8", "What moves with the sector within a metro?", "Each metro compared with itself, 2010–2022, for filers, grassroots and spending; and which design decisions change the answer", $BLUE ),
  @( "9", "Why past studies disagree", "Six of 36 studies estimate within-place models; their results compared panel to panel with the multiverse", $ORANGE ),
  @( "10", "Designs that can say what changes a sector", "Three limits of current designs and their fixes; open questions; what funders and governments can use now", $DARK ) )
for ( $k = 0; $k -lt 3; $k++ ) {
  $l = 40 + $k * 300
  Badge $s $cols3[ $k ][ 0 ] $l 140 64 $cols3[ $k ][ 3 ] | Out-Null
  $a = T $s $cols3[ $k ][ 1 ] $l 222 270 10 22 $DARK $true $HEAD 1 $false "Part question" 1 $true
  T $s $cols3[ $k ][ 2 ] $l ( $a.Top + $a.Height + 10 ) 270 10 15 $MUTED $false $BODY 1 $false "Part text" 1 $true | Out-Null
}
Take $s "The goal is practical: tell local foundations and governments what a stronger sector goes with, and what their investments can change" 420
Num $s
Notes $s "Part 8 is the multiverse's findings, led by the within-metro estimates. Part 9 compares those estimates with the six within-place studies in the literature and treats the 30 cross-sectional studies as description. Part 10 sets out the limits of current designs, their fixes, and the analyses that would serve funders and governments."

# =============================================================================================================
# Part 8: Findings
# =============================================================================================================
$SEC[ "8. Findings" ] = $pres.Slides.Count + 1
$s = Divider $pres "8" "Findings: what changes within a metro" "Run v11: 432,432 specifications of the 13-covariate model; filers, grassroots and spending reported separately"
Notes $s "Grassroots: every registered-stock specification refit with registered non-filers as the outcome (39,312 specifications). Filers and grassroots disagree on several covariates, so a pooled count summary averages opposite answers."

$s = NewSlide $pres
Head $s "8" "Within a metro, each place is its own control"
$y1 = Pt $s "387 × 13" "metros × years, with metro and year fixed effects" "Stable differences between places (history, culture, region) and shocks common to all places are removed." 40 130 270 $BLUE 44
$y2 = Pt $s "95–99%" "of covariate variance lies between metros, and is set aside" "Slow-moving covariates (composition, education, religion) leave little to estimate from, so their within estimates are noisy (D3)." 345 130 270 $ORANGE 44
$y3 = Pt $s "Closer to causal" "but not causal" "Fixed effects do not remove changes that coincide with a covariate. Most credible for fast-moving covariates: growth, government, need." 650 130 270 $DARK 36
Take $s "The within design answers the funder's question: when conditions in a place change, does its nonprofit sector change with them?" 410
Num $s
Notes $s "Within-metro estimates: metro and year fixed effects, 2010–2022, partial r with degrees of freedom counted in metros. The design cards treat metro fixed-effects estimates as weakly identified for slow-moving covariates (D3). A 2000–2022 window gives the same picture (SE ratio 1.08 for counts, 1.03 for spending; sign agreement 84% and 73%)."

$s = NewSlide $pres
Head $s "8" "Within metros, answers shrink or reverse"
Pic $s "results_within.png" 30 112 620 418 "Three-panel dot plot: for each of 13 covariates, the cross-section median partial r (gray dot) and an arrow to the within-metro median (circle, filled when mostly significant), for filers, grassroots and spending" | Out-Null
Bul $s @( "Filers: only the growth lag (−.15), % nonwhite (−.10) and % BA (+.08) hold within metros.",
          "Grassroots keep most of the signal: 9 of 12 terms significant within metros, several with reversed signs.",
          "Spending: only Medicaid (+.08), public money paid through providers; by subsector, each funding channel shows up.",
          "The pre-1970 endowment is fixed: it explains levels, not change." ) 668 130 252 330 15 $INK "Takeaways" | Out-Null
Ctx $s "Default-model specifications of run v11. Filled: significant (p < .05) with the median's sign in more than half." 668 470 252 | Out-Null
Num $s
Notes $s "Source: R/notes/103_ident_by_population.R (D:/MULTIVERSE/data/outline/v11/mv/ident_by_population.csv), default-model specifications. The website's all-specification within medians (05-findings, tbl-stability) differ by .02 or less (for example the grassroots growth kernel is -.19 there and -.20 here)."

$s = NewSlide $pres
Head $s "8" "Three populations, three within-metro stories"
$pp = @(
  @( "Filers", "−.15", "growth lag: established organizations trail population growth", "% nonwhite −.10 · % BA +.08 · poverty, government and Medicaid ≈ 0", $BLUE ),
  @( "Grassroots", "−.13", "state and local government earnings: public provision crowds out", "growth lag −.20 · % BA +.14 · poverty +.09 · turnout +.10 · religious fract. +.10", $ORANGE ),
  @( "Spending", "+.08", "Medicaid: money paid through providers grows organizations", "every other term within ±.06; money changes the size of organizations more than their number", $DARK ) )
for ( $k = 0; $k -lt 3; $k++ ) {
  $l = 40 + $k * 300
  Box $s $l 128 280 6 $pp[ $k ][ 4 ] 1 "Population rule" | Out-Null
  T $s $pp[ $k ][ 0 ] $l 144 280 26 20 $pp[ $k ][ 4 ] $true $HEAD 1 $false "Population" | Out-Null
  Pt $s $pp[ $k ][ 1 ] $pp[ $k ][ 2 ] $pp[ $k ][ 3 ] $l 178 270 $pp[ $k ][ 4 ] 50 18 | Out-Null
}
Take $s "Grassroots carry the within-metro signal; filers mostly track the growth lag; spending tracks public money" 420
Num $s
Notes $s "Median within-metro partial r, default-model specifications of run v11. Grassroots: 9 of 12 time-varying terms are significant within metros in most specifications (% BA, poverty, growth kernel, religious fractionalization, S&L earnings, age SD, turnout, % nonwhite, % 65+). Filers: 3 (growth kernel, % nonwhite, % BA). Spending: 1 (Medicaid)."

$s = NewSlide $pres
Head $s "8" "A cross-section sign is not a within-metro sign"
$rv = @( @( "Covariate", "Population", "Cross-section", "Within metros" ),
         @( "Poverty rate", "Grassroots", "−.07", "+.09" ),
         @( "% nonwhite", "Grassroots", "+.12", "−.09" ),
         @( "S&L govt earnings", "Grassroots", "+.07", "−.13" ),
         @( "% 65+", "Grassroots", "+.03", "−.14" ),
         @( "Age SD", "Filers", "+.08", "−.08 (n.s.)" ),
         @( "Religious fract.", "Filers", "+.09", "−.02 (n.s.)" ) )
$tb = ( Tbl $s $rv 40 130 @( 190, 130, 120, 140 ) 16 38 ).Table
for ( $i = 2; $i -le 7; $i++ ) { Mark $tb $i 4 $( if ( $rv[ $i - 1 ][ 3 ].StartsWith( "+" ) ) { "+" } else { "−" } ); Mark $tb $i 3 $( if ( $rv[ $i - 1 ][ 2 ].StartsWith( "+" ) ) { "+" } else { "−" } ) }
Pt $s "29–42%" "of verdicts change with the identification alone" "38% for filers, 42% for grassroots, 29% for spending. Identification governs % BA, poverty and age SD for filers (η² .69–.73) and % nonwhite, religious fract. and poverty for grassroots (.63–.87)." 666 130 254 $ORANGE 44 18 | Out-Null
Take $s "Cross-sections describe where strong sectors are; within designs describe what moves with them" 420
Num $s
Notes $s "Median partial r, default-model specifications of run v11. Verdicts: significantly positive, not significant, significantly negative; share of matched pairs of specifications that differ only in identification (cross-section vs. pooled vs. within) in which a covariate's verdict changes (05-findings, tbl-impact)."

$s = NewSlide $pres
Head $s "8" "Which question, not which robustness check"
Pic $s "impact.png" 30 112 580 418 "Dot plot of the share of covariate verdicts that change when only one decision changes, for filers, grassroots and spending" | Out-Null
$y = Pt $s "22–44%" "of verdicts change with the population, identification, measure or predictor form" "" 640 128 280 $ORANGE 40 17
$y = Pt $s "5–17%" "with the checks papers usually report: year, winsorizing, log P on the right, money measure" "" 640 ( $y + 18 ) 280 $BLUE 40 17
Ctx $s "Argue the estimand choices (population, identification, unit) from theory; never average across them. Hospitals and universities matter only for spending (23% vs. 2%)." 640 ( $y + 16 ) 280 13 | Out-Null
Num $s
Notes $s "From tbl-impact in 05-findings.qmd. The population row compares filers and grassroots in matched pairs, so it is the same for both; for spending it compares counts and spending. Population is the largest decision for filers (41%); identification is the largest for grassroots (42%)."

$s = NewSlide $pres
Head $s "8" "What holds in every design, and what does not"
Card $s 40 124 430 270 "Holds within metros too" ( "% BA: positive for filers (.31 → .08) and grassroots (.15 → .14)`r" +
  "Growth lag: negative everywhere, and the strongest within-metro term (−.15 filers, −.20 grassroots)`r" +
  "Turnout and religious fract. for grassroots (.20 → .10; .28 → .10)" ) $BLUE "" 21 17
Card $s 490 124 430 270 "Holds only between places" ( "Pre-1970 endowment (.20 filers, .18 grassroots): fixed, so it drops out within metros`r" +
  "Poverty for filers: −.17 across metros, −.02 within`r" +
  "Foundation assets and S&L earnings for filers: .11 and .09 across metros, not significant within" ) $ORANGE "" 21 17
Take $s "Education is the most robust lever; history explains levels but is not something a community can change" 414
Num $s
Notes $s "Cross-section → within-metro medians, default-model specifications of run v11. In the cross-section, % BA is positive in every filer and spending specification and significant in 99–100%; for grassroots, religious fractionalization and turnout are positive in every specification and significant in 98–100% (05-findings, tbl-stability)."

# ---- V2: who responds (subsector strata) ---------------------------------------------------------------------
$s = NewSlide $pres
Head $s "8" "Who responds? Nine subsectors through the full grid"
$y = Pt $s "796,392" "specifications: every filer and spending specification, refit for each of nine subsectors" "Every measurement swap, drop-one and the corporate-HQ add-on. International and mutual benefit are too thin to run." 40 128 290 $BLUE 44 17
$ag = @( @( "Subsector", "Filers, between", "Filers, within", "Spending, within" ),
         @( "Human services", ".95", ".85", ".62" ), @( "Public benefit", ".92", ".64", ".30" ),
         @( "Education", ".88", ".58", ".38" ), @( "Health", ".88", ".53", ".39" ), @( "Arts", ".86", ".74", ".21" ),
         @( "Environment", ".72", ".38", ".20" ), @( "Hospitals", ".59", "−.05", ".64" ),
         @( "Universities", ".57", ".23", ".33" ), @( "Religion-related", ".35", ".32", ".02" ) )
$tb = ( Tbl $s $ag 380 122 @( 170, 120, 110, 140 ) 14 29 ).Table
for ( $i = 2; $i -le 10; $i++ ) { for ( $j = 2; $j -le 4; $j++ ) {
  $v = [double]( $ag[ $i - 1 ][ $j - 1 ].Replace( "−", "-" ) )
  if ( $v -ge .8 ) { Mark $tb $i $j "+" ; $tb.Cell( $i, $j ).Shape.TextFrame.TextRange.Font.Size = 14 }
  elseif ( $v -lt .4 ) { Mark $tb $i $j "−"; $tb.Cell( $i, $j ).Shape.TextFrame.TextRange.Font.Size = 14 } } }
Ctx $s "Correlation of each subsector's partial r with the full sector's, over covariates and matched specifications. Blue ≥ .80; orange < .40." 380 418 540 12 | Out-Null
Take $s "Between metros the civic subsectors tell the full sector's story; within metros each tells its own" 452 40 880 19
Num $s
Notes $s "R/multiverse/113_hq_subsector_strata.R, core (human services, health excl. hospitals) and MV_STRATA_SET=extra (arts, religion-related, education excl. universities, universities, hospitals, environment, public & societal benefit); 796,392 specifications, all fitted. Subsector is an estimand stratum (D11), reported as a layer rather than crossed into the decision-impact table. 05-findings, tbl-strata-agree."

$s = NewSlide $pres
Head $s "8" "Within metros, each filer finding has a carrier"
Pic $s "strata_within_filers.png" 30 112 650 380 "Heat map of median within-metro partial r for seven covariates (rows) in the full sector and nine subsectors (columns), filer counts; outlined cells are significant in at least half the specifications" | Out-Null
Bul $s @( "Growth lag: negative everywhere, carried by health (91% sig.) and human services (69%).",
          "% BA and turnout: human services. Environment reverses % BA (−.07).",
          "% nonwhite: religion-related and education.",
          "Hospitals respond to one term: age SD." ) 700 128 220 330 15 $INK "Takeaways" | Out-Null
Ctx $s "Median within-metro partial r, 2010–2022, full principled grid. Outlined: significant (p < .05) in at least half. * measurement swap." 40 496 640 12 | Out-Null
Num $s
Notes $s "05-findings, tbl-strata-filers. The default-model fork (R/notes/108) found the growth lag negative in all 11 subsectors; the full grid shows that its significance is concentrated in health and human services, so it is a sector-wide sign carried by two subsectors. Per-capita income and unemployment are measurement swaps of the economic block."

$s = NewSlide $pres
Head $s "8" "Within metros, spending follows the funding channel"
Pic $s "strata_within_spending.png" 30 112 650 330 "Heat map of median within-metro partial r for six covariates (rows) in the full sector and nine subsectors (columns), spending; outlined cells are significant in at least half the specifications" | Out-Null
$ch = @( @( "Human services", "direct government: S&L earnings .11, direct spending .09" ),
         @( "Health", "Medicaid .10 (78% of specs significant)" ),
         @( "Environment", "private giving: contributions per return .10" ),
         @( "Public benefit", "income .11" ) )
for ( $k = 0; $k -lt 4; $k++ ) {
  $t = 124 + $k * 78
  T $s $ch[ $k ][ 0 ] 700 $t 220 24 17 $BLUE $true $HEAD | Out-Null
  T $s $ch[ $k ][ 1 ] 700 ( $t + 24 ) 220 44 14 $INK | Out-Null
}
Take $s "The full sector shows none of these channels (≤ .05): each is confined to its own subsector" 452 40 880 19
Num $s
Notes $s "05-findings, tbl-strata-spending. Government funding should be described by delivery channel: direct government for human services, Medicaid for health. Direct general expenditure and contributions per return are measurement swaps."

$s = NewSlide $pres
Head $s "8" "Between metros: one model, with three exceptions"
Card $s 40 120 430 148 "Civic subsectors share it" ( "Human services, public benefit, education, health and arts agree .86–.95 with the full sector`r" +
  "% BA and the endowment are positive in all nine subsectors" ) $BLUE "" 19 15
Card $s 490 120 430 148 "Religion-related: its own model" ( "Religious concentration −.19 (95% of specs significant)`r" +
  "Giving +.11 to +.14; recent growth +.09; agreement .35" ) $ORANGE "" 19 15
Card $s 40 282 430 148 "Hospitals and universities follow growth" ( "Growth lag −.14 and −.17`r" +
  "% BA .03 for hospitals; agreement .57–.59" ) $DARK "" 19 15
Card $s 490 282 430 148 "Arts and environment: age and civic life" ( "% 65+ +.13 for both, against .02 for the full sector`r" +
  "Census mail response −.15 and −.18; environment turnout +.12" ) $AMBER "" 19 15
Take $s "For the civic subsectors, the full sector is a fair summary between metros" 446 40 880 19
Num $s
Notes $s "Cross-section medians, full principled grid (05-findings, 'Who responds'). Religion-related stays a diagnostic stratum: a different model, not a noisier copy of the total."

$s = NewSlide $pres
Head $s "8" "Corporate headquarters: tested, and small"
Pt $s "≤ .01" "average move in the 13 covariates when an HQ measure is added" "Largest .03 (foundation assets); signs flip in 2–4% of matched pairs. 54,252 add-on specifications, three HQ measures." 40 128 270 $BLUE 44 17 | Out-Null
Pt $s "≈ 0" "HQ within metros, and in every subsector" "The largest subsector term is −.08 (environment, between metros). Public float leans negative for counts (−.12 pooled)." 345 128 270 $ORANGE 44 17 | Out-Null
Pt $s "Foundations" "absorb the HQ association between metros" "Non-corporate foundation assets absorb it as much as total assets; corporate foundations alone absorb little." 650 128 270 $DARK 36 17 | Out-Null
Take $s "Corporate presence is not a missing driver: report it as an add-on sensitivity test. These models do not say which way any of the arrows run." 330
Num $s
Notes $s "HQ measures: CBP managing offices with 100+ employees, large public headquarters (SEC), public float. The add-on block (R/lib/42_corporate_hq.R) adds one measure to the full default; it is not a core covariate. Absorption test: R/notes/110 part H. Causal direction is not identified: foundations, education and corporate presence likely explain the same variation, without saying which way each relationship flows (site Part 10, open question 7)."

# =============================================================================================================
# Part 9: Reconciling the literature
# =============================================================================================================
$SEC[ "9. Reconciling the literature" ] = $pres.Slides.Count + 1
$s = Divider $pres "9" "Reconciling the density literature" "Within-place studies compared with within-place estimates; cross-sectional studies read as description"
Notes $s "Site Part 9 (site/09-reconciliation.qmd). Local foundations and governments want to know what changes the size of a nonprofit sector; most density studies compare different places at one point in time and cannot answer that."

$s = NewSlide $pres
Head $s "9" "Six of 36 studies estimate within-place models"
for ( $k = 0; $k -lt 36; $k++ ) {
  $c = $k % 6; $r = [math]::Floor( $k / 6 )
  $sq = Box $s ( 60 + $c * 44 ) ( 136 + $r * 44 ) 36 36 $( if ( $k -lt 6 ) { $BLUE } else { $LIGHT } ) 5 "Study"
}
Box $s 60 410 14 14 $BLUE 5 "Key" | Out-Null; T $s "within-place (unit fixed effects)" 82 407 240 20 14 $INK | Out-Null
Box $s 60 436 14 14 $LIGHT 5 "Key" | Out-Null; T $s "cross-section, pooled, random effects or other" 82 433 280 20 14 $INK | Out-Null
$y = Pt $s "6 studies, 6 designs" "they differ in unit, outcome and period" "" 380 130 540 $BLUE 34 18
Bul $s @( "Units: 50 states, counties, 100 metros, English local authorities",
          "Outcomes: filers, large nonprofits, foundings, dissolutions",
          "Periods: 1971–2011 to 2010–2016, often 5 to 8 years" ) 380 ( $y + 14 ) 540 120 16 $INK | Out-Null
Take $s "The rest compare places at one time, so their signs describe differences shaped by long histories" 400 380 540 18
Num $s
Notes $s "Within: Matsunaga and Yamauchi (2004), Lecy and Van Slyke (2013, models 3-4), Marquis, Davis and Glynn (2013, FE check), Mayer (2025), Shon and Lu (2024), McDonnell, Mohan and Norman (2020). Random effects: Bae and Sohn (2018); Marquis et al. main models. Pooled: Benner and Van Hoomissen (1992), Allard et al. (2023), Lecy and Van Slyke models 1-2. Sixteen single cross-sections; four growth-curve, unconfirmed or meta-analytic studies; organization-level survival and location studies not classified."

$s = NewSlide $pres
Head $s "9" "Disagreements follow the decisions that matter"
$dd = @( @( "Decision", "How the 36 studies differ", "Verdicts changed in the multiverse" ),
         @( "Population (D1)", "Registered, filers, large organizations or new registrations; none isolates grassroots", "37–41%" ),
         @( "Identification (D3)", "30 compare places; 6 compare each place with itself", "29–42%" ),
         @( "Measure (D7)", "Government as its own size vs. funding paid to nonprofits; grants received by the counted organizations", "27–44%" ),
         @( "Size handling (D4–D6)", "13 of 19 impose a per-capita exponent of 1; none estimates it", "16–32%" ),
         @( "Unit (D2)", "States, counties, cities, metros, local authorities", "20–26%" ),
         @( "Reporting", "One specification each; the decisions above are made silently", "—" ) )
$tb = ( Tbl $s $dd 40 124 @( 190, 500, 190 ) 15 40 @( 1, 2 ) ).Table
for ( $i = 2; $i -le 6; $i++ ) { $r = $tb.Cell( $i, 3 ).Shape.TextFrame.TextRange; $r.Font.Bold = -1; $r.Font.Color.RGB = ( C $RUST ); $r.Font.Size = 18 }
Take $s "Much of the literature's disagreement is design variance, not disagreement about the world" 420
Num $s
Notes $s "Verdicts changed: share of matched specification pairs, differing in that decision only, in which a covariate's verdict changes; range across filers, grassroots and spending (05-findings, tbl-impact). Size handling combines predictor form (22–32%), DV form (16–27%) and log P on the right (13–17%). Study counts from site Part 9 and Part 10 (26 place-level studies; 19 with a confirmable functional form)."

$s = NewSlide $pres
Head $s "9" "Panel to panel: the within-place evidence"
$wr = @( @( "Study", "Places, years, outcome", "Need", "Income", "Hetero.", "Gov. funding", "Gov. provision", "Density" ),
         @( "Matsunaga & Yamauchi 2004", "50 states, 1992–99; filers", "+", "−", "0", "+", "−", "" ),
         @( "Lecy & Van Slyke 2013", "counties in 331 metros, 1998–2003", "+", "+", "", "+", "−", "" ),
         @( "Marquis, Davis & Glynn 2013", "100 metros, 1987–2002; large orgs", "", "±", "", "", "−", "" ),
         @( "Mayer 2025", "US counties, 2010–16; entry, exit", "−", "", "", "", "+", "−" ),
         @( "Shon & Lu 2024", "3,129 counties, 2007–15; exits", "", "", "−", "", "", "−" ),
         @( "McDonnell, Mohan & Norman 2020", "England & Wales, 1971–2011", "+", "", "", "", "", "" ),
         @( "Multiverse: filers", "387 metros, 2010–22", "0", "", "−", "0", "0", "" ),
         @( "Multiverse: grassroots", "387 metros, 2010–22", "+", "", "−", "0", "−", "" ),
         @( "Multiverse: spending", "387 metros, 2010–22", "−", "", "0", "+", "0", "" ) )
$tb = ( Tbl $s $wr 40 116 @( 230, 230, 70, 70, 70, 70, 70, 70 ) 13 31 @( 1, 2 ) ).Table
for ( $i = 2; $i -le 10; $i++ ) { for ( $j = 3; $j -le 8; $j++ ) { Mark $tb $i $j $wr[ $i - 1 ][ $j - 1 ] } }
for ( $i = 8; $i -le 10; $i++ ) { $tb.Cell( $i, 1 ).Shape.TextFrame.TextRange.Font.Color.RGB = ( C $BLUE ) }
Ctx $s "+ positive, − negative, 0 null or near zero, ± depends on outcome or subsector. Entry and exit studies are signed by their effect on the stock. Multiverse: median within-metro partial r, ±.05 or more signed. Funding = money paid to nonprofits (multiverse: Medicaid); provision = government's own size (multiverse: S&L earnings)." 40 438 880 13 | Out-Null
Num $s
Notes $s "From site/data/within_results.csv (site Part 9, tbl-within-results). Multiverse cells: poverty, % nonwhite, Medicaid and state and local government earnings; within-metro medians, metro and year fixed effects, 2010–2022. Income and density are not separate multiverse terms (density dependence appears as the growth-kernel lag)."

$s = NewSlide $pres
Head $s "9" "Complement or substitute? Two different variables"
Box $s 40 124 430 264 $TINT 5 "Panel" | Out-Null
Box $s 490 124 430 264 $TINT 5 "Panel" | Out-Null
T $s "Funding paid to nonprofits" 64 140 390 26 20 $DARK $true $HEAD | Out-Null
T $s "Government's own provision" 514 140 390 26 20 $DARK $true $HEAD | Out-Null
Pt $s "complements" "2 of 2 within studies that measure it" "Multiverse: Medicaid +.08 within metros for spending, ≈ 0 for counts. Money flowing to nonprofits grows the size of organizations more than their number." 64 176 390 $BLUE 40 18 15 | Out-Null
Pt $s "substitutes" "3 of 4 within studies: direct spending, government wages, government revenue" "Multiverse: S&L earnings −.13 within metros for grassroots, ≈ 0 for filers. Exception: rising government wages bring more new registrations (Mayer 2025)." 514 176 390 $RUST 40 18 15 | Out-Null
Take $s "The literature's complement-or-substitute debate is two variables moving in opposite directions within places" 410
Num $s
Notes $s "Funding: Matsunaga and Yamauchi (2004), Lecy and Van Slyke (2013). Provision: Matsunaga and Yamauchi (direct state and local spending), Lecy and Van Slyke (government wages), Marquis et al. (government revenue). The literature's funding measure is partly an outcome (grants received by the organizations counted); the multiverse's Medicaid measure is not. More registrations with a shrinking grassroots stock suggests new organizations may not survive: the clearest next test (Part 10)."

$s = NewSlide $pres
Head $s "9" "What within-place evidence supports"
$cl = @( @( "Claim", "Verdict", "Within-place evidence" ),
         @( "Government money paid to nonprofits goes with a larger sector", "Supported", "Two literature studies; the multiverse for spending" ),
         @( "Government's own provision substitutes for nonprofits", "Supported", "Three studies (established organizations); multiverse grassroots; not for new registrations" ),
         @( "Rising need brings more organizations", "Supported", "Three studies; multiverse grassroots; hardship also raises exits" ),
         @( "Sectors are pulled toward a carrying capacity", "Supported", "Density dependence in two studies; slow catch-up after growth in the multiverse" ),
         @( "Rising heterogeneity brings more organizations", "Not supported", "Null or negative in the literature and the multiverse" ),
         @( "Rising income brings more organizations", "Unsettled", "Three studies, three units, three answers" ),
         @( "Rising education and civic participation bring more", "Multiverse only", "% BA +.08 / +.14, turnout +.07 / +.10 (filers / grassroots); no literature tests" ) )
$tb = ( Tbl $s $cl 40 120 @( 330, 140, 410 ) 14 44 @( 1, 3 ) ).Table
for ( $i = 2; $i -le 8; $i++ ) { Mark $tb $i 2 $cl[ $i - 1 ][ 1 ]; $tb.Cell( $i, 1 ).Shape.TextFrame.TextRange.Font.Bold = 0 }
Num $s
Notes $s "From tbl-within-claims in site/09-reconciliation.qmd. Within-metro values here are default-model medians of run v11; the website quotes all-specification medians, which differ by .02 or less."

$s = NewSlide $pres
Head $s "9" "What within-place tests say about the theories"
$th = @(
  @( "Interdependence", "Supported for funding, not provision", "Funding paid to nonprofits complements them; government's own provision substitutes. Tests that use government size measure the wrong thing.", $BLUE ),
  @( "Government failure", "Half right", "Substitution holds within places. Demand heterogeneity does not: null or negative in the literature and the multiverse.", $AMBER ),
  @( "Need", "Supported", "Organizations follow rising need, mainly grassroots; hardship also shortens organizations' lives.", $BLUE ),
  @( "Ecology", "Supported wherever tested", "Density dependence and slow catch-up toward a carrying capacity: the most consistent within-place results.", $BLUE ),
  @( "Supply", "Divided; positive in the multiverse", "Income: three studies, three answers. % BA rises with the sector within metros (+.08 filers, +.14 grassroots).", $AMBER ),
  @( "Social capital", "Tested only in the multiverse", "Turnout rises with the sector within metros (+.07 filers, +.10 grassroots).", $MUTED ) )
for ( $k = 0; $k -lt 6; $k++ ) {
  $c = $k % 3; $r = [math]::Floor( $k / 3 )
  Card $s ( 40 + $c * 300 ) ( 120 + $r * 204 ) 280 190 $th[ $k ][ 0 ] $th[ $k ][ 2 ] $th[ $k ][ 3 ] $th[ $k ][ 1 ] 20 15
}
Num $s
Notes $s "From tbl-within-theory and the theory notes in site Part 9. Government failure predicts that heterogeneity raises density and government provision lowers it; interdependence that government funding raises density; ecology predicts density dependence. Marquis et al. never frame an interdependence test, but their fixed-effects model includes government revenue, negative within metros: an implicit test."

$s = NewSlide $pres
Head $s "9" "Newer studies mostly strengthen the claims"
Card $s 40 124 430 250 "Strengthen" ( "Carrying capacity: density dependence within counties (Mayer 2025; Shon & Lu 2024)`r" +
  "Need: density rises as an area becomes more deprived (McDonnell et al. 2020)`r" +
  "Heterogeneity raises turnover, not density (Shon & Lu 2024)" ) $BLUE "" 21 17
Card $s 490 124 430 250 "Compete" ( "Rising government wages bring more new registrations (Mayer 2025), while the multiverse's grassroots stock shrinks with government.`r" +
  "Both hold if new organizations do not survive: the main open question." ) $ORANGE "" 21 17
T $s "Gaps the descriptive studies reveal" 40 392 880 22 16 $DARK $true $HEAD | Out-Null
T $s "Spatial spillovers between neighboring counties  ·  rural counties outside metro and micro areas  ·  where organizations are based is not always where they serve" 40 420 880 44 15 $MUTED | Out-Null
Num $s
Notes $s "Spillovers: Kim (2026), Never (2016). Rural safety nets: Shapiro et al. (2021). Who is served: Marwell (2026). All three gaps are carried into Part 10."

$s = NewSlide $pres
Head $s "9" "Seven shortfalls in the existing literature"
$sf = @(
  @( "Too few within-place designs", "6 of 36; units, outcomes and periods differ too much to pool" ),
  @( "Short panels, slow covariates", "5 to 8 years, with covariates that barely change" ),
  @( "The population is unstated or pooled", "none isolates grassroots, who answer differently" ),
  @( "Government measured as size", "the theory concerns funding; the two move in opposite directions" ),
  @( "Measures carry size or the outcome", "counts and logged totals carry size; grants received are partly the outcome" ),
  @( "Stocks and flows are not linked", "do conditions that bring organizations also let them survive?" ),
  @( "One specification is reported", "population, identification and unit are chosen silently" ) )
for ( $k = 0; $k -lt 7; $k++ ) {
  $c = $( if ( $k -lt 4 ) { 0 } else { 1 } ); $r = $( if ( $k -lt 4 ) { $k } else { $k - 4 } )
  $l = 40 + $c * 450; $t = 128 + $r * 96
  Badge $s "$( $k + 1 )" $l $t 40 $ORANGE | Out-Null
  T $s $sf[ $k ][ 0 ] ( $l + 56 ) ( $t - 2 ) 370 24 19 $DARK $true $HEAD | Out-Null
  T $s $sf[ $k ][ 1 ] ( $l + 56 ) ( $t + 26 ) 370 40 15 $MUTED | Out-Null
}
Box $s 490 416 430 90 $DARK 5 "Callout" | Out-Null
T $s "The multiverse fills the first, third and seventh directly: one within-metro design, three populations, every defensible measure, reported together." 512 426 386 70 15 "FFFFFF" $false $HEAD 1 $true "Callout text" 3 | Out-Null
Num $s
Notes $s "From the synthesis of site Part 9 ('Shortfalls in the existing literature')."

# =============================================================================================================
# Part 10: Where the research goes
# =============================================================================================================
$SEC[ "10. Where research goes" ] = $pres.Slides.Count + 1
$s = Divider $pres "10" "Where the research goes from here" "Toward a framework that local foundations and governments can use"
Notes $s "Site Part 10 (site/10-next.qmd): what the work already offers, the limits of current designs and how to fix them, open questions, and new data, methods and analyses."

$s = NewSlide $pres
Head $s "10" "Three limits of current designs, three fixes"
$lim = @(
  @( "95–99%", "Panels cannot see slow-moving variables", "of covariate variance is between metros", "Hybrid within-between models, long differences, historical or shift-share instruments", $BLUE ),
  @( "5 / 9 yrs", "Density is a stock that adjusts slowly", "half-life of catch-up after growth (filers / grassroots)", "Partial-adjustment models; growth and decline separately; control for history", $ORANGE ),
  @( "0 of 19", "Most studies impose a scaling exponent", "studies estimate how density scales with size", "SAMIs, or log-log models with log population on the right", $DARK ) )
for ( $k = 0; $k -lt 3; $k++ ) {
  $l = 40 + $k * 300
  T $s $lim[ $k ][ 1 ] $l 124 280 52 20 $DARK $true $HEAD 1 $false "Limit" | Out-Null
  $y = Pt $s $lim[ $k ][ 0 ] $lim[ $k ][ 2 ] "" $l 180 280 $lim[ $k ][ 4 ] 44 15
  Box $s $l 318 280 150 $WARM 5 "Fix box" | Out-Null
  T $s "Fix" ( $l + 18 ) 330 244 20 14 "B4471A" $true | Out-Null
  T $s $lim[ $k ][ 3 ] ( $l + 18 ) 354 244 100 17 $INK $false $HEAD 1 $true "Fix text" | Out-Null
}
Num $s
Notes $s "From site Part 10, 'Limits of current designs, and how to fix them'. The three problems run through the density literature, including its best within-place studies; each has a known fix."

$s = NewSlide $pres
Head $s "10" "Slow-moving variables need other designs"
Pt $s "≤ .03 SD" "within-metro effects in hybrid models" "" 40 124 280 $ORANGE 36 16 | Out-Null
Pt $s ".13–.42 SD" "between-metro effects, same models" "" 330 124 300 $BLUE 36 16 | Out-Null
Ctx $s "A null within-place estimate for race or education is not evidence of no effect: the design cannot see one. Interpolated covariates, decades-long timing and reverse causation compound it." 650 128 270 13 | Out-Null
$sp = @( @( "Specification", "What it identifies", "Use it for" ),
         @( "Hybrid (within-between)", "Long-run (between) and short-run (within) association in one model", "Default for panels" ),
         @( "Long differences", "10–20-year change on covariate change, from the starting level", "Composition, education" ),
         @( "Shift-share or historical instruments", "Variation driven by past settlement or historical institutions", "Causal claims on diversity, education" ),
         @( "Event studies", "Response to a sudden shock: resettlement, plant closure, disaster", "Short-run causal effects" ),
         @( "Cohort or entry models", "Whether new organizations form where composition changes", "Separating today from the inherited stock" ) )
Tbl $s $sp 40 226 @( 250, 420, 210 ) 14 40 @( 1, 2, 3 ) | Out-Null
Num $s
Notes $s "Hybrid models: Mundlak (1978), Bell and Jones (2015). Instruments: land-grant colleges for education (Moretti 2004); past settlement for immigration (Card 2001); shift-share validity (Goldsmith-Pinkham et al. 2020). The multiverse already includes cross-section, between, within and long-difference estimators, and hybrid models as evidence (D3): answers to different questions, not more and less robust versions of one answer."

$s = NewSlide $pres
Head $s "10" "Density lags growth and carries its history"
$y = Pt $s "5 / 9 years" "half-life of catch-up after a metro grows (filers / grassroots)" "" 40 124 420 $BLUE 40 16
$y = Pt $s "~35 years" "half-life of the Sunbelt deficit across metros" "about 25% for the fastest-growing fifth; a lag, not a trait: fast growers add as many entrants per resident" 40 ( $y + 14 ) 420 $ORANGE 40 16
$y = Pt $s "61 vs. 25" "nonprofit jobs per 1,000 residents, Northeast vs. South" "similar for-profit employment; older sectors and the pre-1970 endowment carry much of it" 40 ( $y + 14 ) 420 $DARK 40 16
T $s "How to model it" 500 124 420 24 20 $DARK $true $HEAD | Out-Null
$fx = @( "Model adjustment, not just levels: partial-adjustment or growth-kernel lags",
         "Estimate gains and losses separately: decline is asymmetric",
         "Control for history (inherited size, sector age, earlier growth), reported with and without",
         "Treat market share as a benchmark or outcome, not a control",
         "Link stocks and flows: entry, survival and crossing the filing floor" )
for ( $k = 0; $k -lt 5; $k++ ) {
  Badge $s "$( $k + 1 )" 500 ( 164 + $k * 64 ) 30 $ORANGE | Out-Null
  T $s $fx[ $k ] 544 ( 164 + $k * 64 ) 376 56 16 $INK | Out-Null
}
Num $s
Notes $s "Facts 3 and 5 (stylized facts) and D8. A model of density levels that ignores the lag reads every fast-growing place as under-served and every shrinking one as over-served; covariates that go with growth (in-migration, diversity, Sunbelt location) absorb the lag. Organizational ecology has described this dynamic for decades (Hannan and Freeman 1977)."

$s = NewSlide $pres
Head $s "10" "Most studies impose a scaling exponent of 1"
$bars = @( @( "Per capita or population offset", 13, $ORANGE ), @( "Raw counts, population linear or absent", 5, $ORANGE ),
           @( "Logged outcome without log population", 1, $ORANGE ), @( "Log-log or SAMI (exponent estimated)", 0, $BLUE ), @( "Not confirmable", 7, $LIGHT ) )
T $s "How 26 place-level studies handle population" 40 122 520 22 17 $DARK $true $HEAD | Out-Null
for ( $k = 0; $k -lt 5; $k++ ) {
  $t = 160 + $k * 50
  T $s $bars[ $k ][ 0 ] 40 $t 230 40 15 $INK $false $BODY 3 $false "Bar label" 3 | Out-Null
  if ( $bars[ $k ][ 1 ] -gt 0 ) { Box $s 280 ( $t + 6 ) ( $bars[ $k ][ 1 ] * 18 ) 28 $bars[ $k ][ 2 ] 1 "Bar" | Out-Null }
  T $s "$( $bars[ $k ][ 1 ] )" ( 288 + $bars[ $k ][ 1 ] * 18 ) $t 50 40 18 $DARK $true $HEAD 1 $false "Bar value" 3 | Out-Null
}
$y = Pt $s "1.0 vs. 1.27" "scaling exponents across metros: filer counts vs. spending" "Per-capita ratios impose 1; where the true exponent differs, every size-correlated covariate absorbs the gap." 620 124 300 $BLUE 34 16
$y = Pt $s "13–32%" "of verdicts change with size-handling decisions" "predictor form, DV form, log P on the right" 620 ( $y + 14 ) 300 $ORANGE 34 16
Take $s "Size handling is a fixable error, not a judgment call: estimate the exponent (SAMI), and enter totals the same way" 430
Num $s
Notes $s "From site Part 10, 'Most studies do not account for scaling'. All six within-place studies impose an exponent of 1 or enter population linearly. Spending scales at 1.46 across counties. SAMIs (Bettencourt et al. 2010): log density regressed on log population year by year, the residual is the SAMI; for counts with zeros use Poisson with log population as a regressor, not an offset; never log(1 + x); in panels use year-specific SAMIs with place and year fixed effects."

$s = NewSlide $pres
Head $s "10" "How the literature should proceed"
$st9 = @( @( "Within-place by default", "cross-sections as description" ), @( "Longer panels", "favor covariates that move" ), @( "Use events", "event studies, DiD, synthetic control" ),
          @( "Name the population", "filers, grassroots, spending (D1)" ), @( "Funding is not provision", "and not grants received" ), @( "Link stocks and flows", "entry, survival, the filing floor" ),
          @( "Handle size explicitly", "log-log or SAMIs (D4, D6)" ), @( "Report the decisions", "a decision table or small multiverse" ), @( "Shared, frozen data", "so studies differ only by design" ) )
for ( $k = 0; $k -lt 9; $k++ ) {
  $c = $k % 3; $r = [math]::Floor( $k / 3 ); $l = 40 + $c * 300; $t = 128 + $r * 128
  Box $s $l $t 280 112 $TINT 5 "Step card" | Out-Null
  Badge $s "$( $k + 1 )" ( $l + 16 ) ( $t + 16 ) 34 $( if ( $k -lt 3 ) { $BLUE } elseif ( $k -lt 6 ) { $ORANGE } else { $DARK } ) | Out-Null
  $a = T $s $st9[ $k ][ 0 ] ( $l + 62 ) ( $t + 16 ) 204 10 19 $DARK $true $HEAD 1 $false "Step" 1 $true
  T $s $st9[ $k ][ 1 ] ( $l + 62 ) ( $a.Top + $a.Height + 4 ) 204 10 15 $MUTED $false $BODY 1 $false "Step text" 1 $true | Out-Null
}
Num $s
Notes $s "From site Part 9, 'How the literature should proceed'. Blue: identification and design. Orange: measurement. Dark: reporting and data. Events sharpen within-place designs into causal ones."

$s = NewSlide $pres
Head $s "10" "Open questions, and how to answer them"
$oq = @( "What is causal? Nothing here is yet", "Why does the Northeast have twice the South's nonprofit jobs?", "How do grassroots organizations become filers?",
         "Do shocks such as disasters reset the sector?", "Does local giving respond to tax policy (2018)?", "More organizations, or larger ones?" )
T $s "Open questions" 40 122 420 24 20 $DARK $true $HEAD | Out-Null
for ( $k = 0; $k -lt 6; $k++ ) {
  Badge $s "$( $k + 1 )" 40 ( 162 + $k * 54 ) 30 $ORANGE | Out-Null
  T $s $oq[ $k ] 84 ( 162 + $k * 54 ) 380 30 16 $INK $false $BODY 1 $false "Question" 3 | Out-Null
}
Card $s 490 122 430 186 "New data" ( "Government grants received (990 line 1e, 2020 on)  ·  hospital ownership and state contracting (AHA, CMS, Medicaid)  ·  990-N and 1023-EZ for the grassroots pipeline  ·  local investments as treatments (990-PF and Schedule I grants)  ·  nonprofit employment after 2022  ·  corporate giving measured directly" ) $BLUE "" 19 15
Card $s 490 322 430 186 "New methods" ( "Event studies and synthetic control  ·  stock-flow models across the filing floor  ·  spatial dependence and nonlinear need  ·  small-area estimation for rural places  ·  a multiverse for causal designs (timing, comparison group, window)" ) $ORANGE "" 19 15
Num $s
Notes $s "From site Part 10. The regional gap's leading explanation is institutional: who owns hospitals and how states contract for services (Salamon 1987). Filer catch-up comes from existing organizations crossing the filing floor, not new registrations. The fastest risers include several disaster-hit metros (New Orleans, Gulfport, Santa Rosa, Chico, Redding). Itemized contributions break at the 2018 tax change."

$s = NewSlide $pres
Head $s "10" "What communities can use today"
T $s "Within-place evidence supports four statements" 40 122 420 24 18 $DARK $true $HEAD | Out-Null
$ss4 = @( @( "Funding", "public money paid to nonprofits goes with a larger sector, mainly larger organizations" ),
          @( "Provision", "when government provides more itself, nonprofits do not grow alongside it" ),
          @( "Need", "rising need brings new, small organizations; hardship also shortens their lives" ),
          @( "Time", "sectors respond slowly: growth and investment take years to show up in density" ) )
for ( $k = 0; $k -lt 4; $k++ ) {
  $t = 160 + $k * 66
  T $s $ss4[ $k ][ 0 ] 40 $t 110 26 20 $BLUE $true $HEAD | Out-Null
  T $s $ss4[ $k ][ 1 ] 150 ( $t + 2 ) 310 56 15 $INK | Out-Null
}
T $s "Analyses that would serve them" 500 122 420 24 18 $DARK $true $HEAD | Out-Null
$an = @( @( "Benchmark tool", "filer, grassroots and spending SAMIs against matched peer places" ),
         @( "Gap diagnosis", "history vs. the growth lag vs. current conditions: only the last can be acted on" ),
         @( "Capacity indicators", "share filing, crossing the floor, survival: leading indicators" ),
         @( "Evaluation guidance", "which design choices change the answer, and the horizon needed" ) )
for ( $k = 0; $k -lt 4; $k++ ) {
  $t = 160 + $k * 66
  T $s $an[ $k ][ 0 ] 500 $t 190 26 17 $ORANGE $true $HEAD | Out-Null
  T $s $an[ $k ][ 1 ] 696 ( $t + 2 ) 224 56 15 $INK | Out-Null
}
Take $s "The causal effect of a specific local investment is still unknown: the gap the next within-place and event studies should close" 436
Num $s
Notes $s "From the end of site Part 9 and 'Analyses that would serve funders and governments' in Part 10. A five-year grant cycle should not expect to move the level of density; the SAMI compares like with like, so a small town is not judged against a large city."

$s = NewSlide $pres $DARK
T $s "What the multiverse says" 60 40 840 50 34 "FFFFFF" $true $HEAD 1 $false "Title" 3 | Out-Null
$cl3 = @(
  @( "8", "Within metros, the populations part ways", "Grassroots carry the signal; filers track the growth lag; by subsector, spending follows its funding channel (government, Medicaid, giving)." ),
  @( "9", "Past disagreement is mostly design variance", "Population, identification, measurement and size handling change 16–44% of verdicts; funding and provision are different variables." ),
  @( "10", "The next designs are known", "Hybrid and event designs, stock-flow models and SAMIs on shared data, reported as small multiverses." ) )
for ( $k = 0; $k -lt 3; $k++ ) {
  $t = 128 + $k * 116
  Badge $s $cl3[ $k ][ 0 ] 60 $t 48 $ORANGE | Out-Null
  T $s $cl3[ $k ][ 1 ] 128 ( $t - 2 ) 780 30 22 "FFFFFF" $true $HEAD | Out-Null
  T $s $cl3[ $k ][ 2 ] 128 ( $t + 32 ) 780 50 16 $LIGHT | Out-Null
}
T $s "Nothing here is causal: the within-metro estimates say what moves with a sector, and the multiverse says which design choices move that answer." 60 476 840 40 14 $LIGHT $false $BODY 1 $true "Footer" | Out-Null
Notes $s "One line per part of the website: Part 8 findings, Part 9 reconciliation, Part 10 next steps."

# =============================================================================================================
# Appendix
# =============================================================================================================
$SEC[ "Appendix" ] = $pres.Slides.Count + 1
$s = NewSlide $pres
Head $s "A" "Cross-section results by population"
Pic $s "results_stability.png" 30 112 620 418 "Median partial r of each covariate across all cross-section specifications, by population, with the share significant" | Out-Null
Bul $s @( "% BA is robust for filers and spending; religious fract. and turnout for grassroots.",
          "The endowment is positive for all three (90–96% sign agreement).",
          "% nonwhite has opposite signs for filers (−.07) and grassroots (+.11)." ) 668 140 252 300 15 $INK "Takeaways" | Out-Null
Num $s
Notes $s "From tbl-stability in 05-findings.qmd: every cross-section specification of run v11 in which the covariate appears, every covariate set included."

$s = NewSlide $pres
Head $s "A" "Following every card at once sharpens the answer"
Pic $s "results_naive_rec.png" 30 112 620 418 "Naive and recommended median partial r by covariate and population" | Out-Null
Bul $s @( "Filers: % nonwhite (−.17) and poverty (−.23) become clear findings.",
          "Grassroots: religious fract. (.36) and turnout (.25) are significant in every recommended specification.",
          "Spending: Medicaid (.17) and age SD (.15) join % BA and the endowment." ) 668 140 252 300 15 $INK "Takeaways" | Out-Null
Num $s
Notes $s "Naive: every default-model specification of a population. Recommended: 42 specifications each, following every design card (cross-section and metro; log-log or SAMI outcome; SAMI-form predictors or logged with log P on the right; OLS, division FE or state FE). From tbl-naive in 05-findings.qmd."

$s = NewSlide $pres
Head $s "A" "Sensitivity analyses: reported, not forked"
$sens = @( @( "Check", "Largest effect" ),
           @( "Outlying cases (DC, Alaska and Hawaii, size extremes)", "Median |Δr| ≤ .013, less than winsorizing (.016)" ),
           @( "Covariate-outlier trim (|z| > 4)", "% 65+ moves .07, age SD .05 (Utah and retirement metros)" ),
           @( "City size (250k split; quadratic size term)", "Poverty for filers weakens in large metros, stays negative" ),
           @( "Interactions and squares (104 terms)", "10 (counts) and 4 (spending) survive BH" ),
           @( "Religion-related and mutual-benefit filers dropped", "Partial r correlates .997 (counts), .991 (spending)" ),
           @( "2018 tax law", "Other covariates ≤ .023; contribution terms +.05" ),
           @( "Revenue floor (50k real vs. none)", "Median |Δr| .018; no median moves more than .04" ),
           @( "Multi-state metros dropped", "Median |Δr| .009–.015; spending endowment about halves" ),
           @( "Within window 2000–2022 instead of 2010–2022", "SE ratio 1.08 counts, 1.03 spending; sign agreement 84%, 73%" ),
           @( "Corporate HQ add-on (54,252 specs; nine subsectors)", "Other terms move .01 (largest .03); HQ ≈ 0 within metros" ) )
$tb = ( Tbl $s $sens 40 116 @( 420, 460 ) 14 31 @( 1, 2 ) ).Table
Ctx $s "None is a fork: each is smaller than winsorizing (a fork that changes 13% of verdicts) or confined to one term the paper can state directly." 40 470 880 13 | Out-Null
Num $s
Notes $s "From tbl-sensitivity in 05-findings.qmd and R/notes/101_lean_open_checks.R (revenue floor, multi-state metros, 2000–2022 within window)."

# ---- sections, save and export --------------------------------------------------------------------------------
foreach ( $k in @( $SEC.Keys ) ) { $pres.SectionProperties.AddBeforeSlide( $SEC[ $k ], $k ) | Out-Null }
if ( Test-Path $out ) { Remove-Item $out -Force }
$pres.SaveAs( $out, 24 )
$n = $pres.Slides.Count
if ( $Export ) {
  New-Item -ItemType Directory -Force $Export | Out-Null
  for ( $k = 1; $k -le $n; $k++ ) { $pres.Slides.Item( $k ).Export( ( Join-Path $Export ( "s{0:D2}.png" -f $k ) ), "PNG", 1600, 900 ) }
}
$pres.Close()
if ( $had -eq 0 -and $app.Presentations.Count -eq 0 ) { $app.Quit() }
[System.Runtime.InteropServices.Marshal]::ReleaseComObject( $app ) | Out-Null
"Saved $out ($( (Get-Item $out).Length ) bytes, $n slides)"
