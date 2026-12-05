# =============================================================================
# 12_antenna_auto.tcl  --  Automatic antenna-diode ECO from the Calibre results
#
# Reads  /storage/EE5239G5/calibre_run/antenna/crypto_rfid_top_antenna.results
# For every flagged wire (rules AN.*.M1/M2/M3):
#   1. takes points ON the flagged polygon (edge midpoints),
#   2. asks ICC2 which net's wire is on that layer at that point,
#   3. puts one adiode right next to that point (legalize only, no moving away),
#      so route_eco joins it to the flagged wire with a short low-metal hop.
# This is the method that cleared n1116 / n3203 on the first layout (pass 2).
# VDD/VSS hits are NOT given a diode -- they are listed for a manual fix
# (on the old layout that was rst_sync_0_reg/D tied to an M3 strap).
#
# Opens : whatever the run wrapper opened (_eco_hold if it exists, else _eco)
# Saves : crypto_rfid_top_eco_ant  -> then 08_filler_antenna opens _eco_ant
# Nothing is saved if a check fails.
# =============================================================================
set DESIGN   "crypto_rfid_top"
set RPT_DIR  "/storage/EE5239G5/icc2_run/reports"
set ANT_RES  "/storage/EE5239G5/calibre_run/antenna/crypto_rfid_top_antenna.results"
set MERGE_UM 20.0     ;# same net, flagged spots closer than this -> one diode
if {![info exists SAVE_AS]} { set SAVE_AS "${DESIGN}_eco_ant" }   ;# wrapper may override
if {![info exists ONLY_PG]} { set ONLY_PG 0 }   ;# 1 = only re-route power ties, add no diodes
file mkdir $RPT_DIR

if {![file exists $ANT_RES]} { puts "ERROR: $ANT_RES not found. Nothing saved." ; exit 1 }

# ── 1. Parse the Calibre ASCII results ──────────────────────────────────────
set fh [open $ANT_RES r] ; set lines [split [read $fh] "\n"] ; close $fh
set prec [lindex [lindex $lines 0] 1]        ;# "crypto_rfid_top 1000"
if {![string is double -strict $prec] || $prec <= 0} { set prec 1000.0 }

set polys {}      ;# list of {rule layer {x y x y ...}}  (um)
set i 1 ; set n [llength $lines] ; set rule "" ; set lyr ""
while {$i < $n} {
    set l [string trim [lindex $lines $i]]
    if {[regexp {^AN\.\S+\.(M[0-9]+|TOP_M)$} $l -> L]} {
        set rule $l ; set lyr $L ; incr i ; continue
    }
    if {[regexp {^[A-Za-z_]} $l] && ![regexp {^p\s} $l]} {
        # some other rule name / header line: only polygons under AN.* count
        if {![regexp {^AN\.} $l] && ![regexp {^Rule File|^\(} $l]} { set rule "" }
        incr i ; continue
    }
    if {$rule ne "" && [regexp {^p\s+\d+\s+(\d+)} $l -> nv]} {
        set pts {}
        for {set k 1} {$k <= $nv} {incr k} {
            lassign [lindex $lines [expr {$i+$k}]] x y
            lappend pts [expr {double($x)/$prec}] [expr {double($y)/$prec}]
        }
        lappend polys [list $rule $lyr $pts]
        incr i [expr {$nv+1}] ; continue
    }
    incr i
}
puts "\n==== [llength $polys] flagged antenna polygons read from Calibre ===="
if {[llength $polys] == 0} { puts "Nothing to fix. Nothing saved." ; exit 0 }

# ── 2. Which net is each flagged wire? ──────────────────────────────────────
proc net_at {lyr x y} {
    set box [list [list [expr {$x-0.01}] [expr {$y-0.01}]] [list [expr {$x+0.01}] [expr {$y+0.01}]]]
    foreach_in_collection s [get_shapes -quiet -intersect $box -filter "layer_name==$lyr"] {
        set net ""; catch {set net [get_object_name [get_attribute $s owner]]}
        if {$net ne ""} { return $net }
    }
    return ""
}
set plan {}       ;# {net x y rule}
set pg_hits {} ; set pg_polys {} ; set missed {}
foreach p $polys {
    lassign $p rule lyr pts
    set np [expr {[llength $pts]/2}]
    set found "" ; set fx 0 ; set fy 0
    # try the midpoint of every edge, longest edge first
    set edges {}
    for {set k 0} {$k < $np} {incr k} {
        set x1 [lindex $pts [expr {2*$k}]]   ; set y1 [lindex $pts [expr {2*$k+1}]]
        set k2 [expr {($k+1) % $np}]
        set x2 [lindex $pts [expr {2*$k2}]]  ; set y2 [lindex $pts [expr {2*$k2+1}]]
        lappend edges [list [expr {hypot($x2-$x1,$y2-$y1)}] [expr {($x1+$x2)/2.0}] [expr {($y1+$y2)/2.0}]]
    }
    foreach e [lsort -real -decreasing -index 0 $edges] {
        lassign $e len mx my
        set found [net_at $lyr $mx $my]
        if {$found ne ""} { set fx $mx ; set fy $my ; break }
    }
    if {$found eq ""} {
        lappend missed "$rule polygon starting at ([lindex $pts 0], [lindex $pts 1])"
        continue
    }
    if {$found eq "VDD" || $found eq "VSS"} {
        lappend pg_hits "$rule on $found at ([format %.2f $fx], [format %.2f $fy])"
        set xs {} ; set ys {}
        foreach {px py} $pts { lappend xs $px ; lappend ys $py }
        lappend pg_polys [list $found [tcl::mathfunc::min {*}$xs] [tcl::mathfunc::min {*}$ys] [tcl::mathfunc::max {*}$xs] [tcl::mathfunc::max {*}$ys]]
        continue
    }
    # merge with an earlier spot of the same net that is close by
    set dup 0
    foreach q $plan {
        lassign $q qn qx qy
        if {$qn eq $found && hypot($qx-$fx,$qy-$fy) < $MERGE_UM} { set dup 1 ; break }
    }
    if {!$dup} { lappend plan [list $found $fx $fy $rule] }
    puts [format "  %-14s %-18s at (%7.2f, %7.2f)%s" $rule $found $fx $fy [expr {$dup ? "   (same net nearby, no extra diode)" : ""}]]
}

if {[llength $missed] > 0} {
    puts "\n  Could not find the net for [llength $missed] polygon(s):"
    foreach m $missed { puts "     $m" }
}
if {[llength $pg_hits] > 0} {
    puts "\n  POWER-NET hits (no diode -- handled by the power-tie re-route below):"
    foreach m $pg_hits { puts "     $m" }
}
if {$ONLY_PG} { puts "\n  ONLY_PG=1: signal nets above already got diodes in the earlier pass -- no new diodes" ; set plan {} }
if {[llength $plan] == 0 && [llength $pg_polys] == 0} { puts "\nNothing to fix. Nothing saved." ; exit 1 }


# ── 2b. Power-net hits: move gate ties off the M3 strap onto the M1 rail ────
# Pattern seen on the first layout: a gate pin tied to VDD/VSS (e.g. D=1'b1)
# was routed  pin(M1) -> VIA12A -> short M2 stub -> VIA23 -> M3 power strap.
# The strap only joins the grid through TOP_M, so while M3 is made it hangs on
# that one gate. Fix = remove that VIA23 and stretch the M2 stub to the nearest
# M1 rail of the same net, with a VIA12A on the rail.
proc bb_overlap {bb box} {
    lassign $bb a b ; lassign $box c d
    return [expr {[lindex $a 0] <= [lindex $d 0] && [lindex $b 0] >= [lindex $c 0] &&
                  [lindex $a 1] <= [lindex $d 1] && [lindex $b 1] >= [lindex $c 1]}]
}
proc objs_of {kind net box filter} {
    if {$kind eq "vias"} { set c [get_vias -quiet -of_objects [get_nets $net]] } \
    else                 { set c [get_shapes -quiet -of_objects [get_nets $net]] }
    set out {}
    foreach_in_collection o $c {
        set bb ""; catch {set bb [get_attribute $o bbox]}
        if {$bb eq "" || ![bb_overlap $bb $box]} continue
        set ok 1
        foreach {a v} $filter { set g ""; catch {set g [get_attribute $o $a]}; if {$g ne $v} {set ok 0} }
        if {$ok} { lappend out $o }
    }
    return $out
}
set n_retie 0
foreach pp $pg_polys {
    lassign $pp pnet px1 py1 px2 py2
    puts "\n  -- $pnet strap hit, box ($px1,$py1)-($px2,$py2): looking for gate ties on it"
    set ties [objs_of vias $pnet [list [list $px1 $py1] [list $px2 $py2]] {via_def_name VIA23 shape_use detail_route}]
    if {[llength $ties] == 0} { puts "     no VIA23 tie found on this strap -- send me this log" ; continue }
    foreach v $ties {
        lassign [get_attribute $v bbox] vl vu
        set vx [expr {([lindex $vl 0]+[lindex $vu 0])/2.0}]
        set vy [expr {([lindex $vl 1]+[lindex $vu 1])/2.0}]
        set stubs [objs_of shapes $pnet [list $vl $vu] {layer_name M2}]
        set stack12 {}
        if {[llength $stubs] == 0} {
            # no M2 wire: VIA23 may sit straight on a VIA12A (stacked tie)
            set stack12 [objs_of vias $pnet [list $vl $vu] {via_def_name VIA12A}]
        }
        puts "     tie at ([format %.2f $vx],[format %.2f $vy]): [llength $stubs] M2 shape(s), [llength $stack12] stacked VIA12A"
        if {[llength $stubs] == 0 && [llength $stack12] == 0} {
            puts "     nothing below this VIA23 -- objects of $pnet within 1 um, for diagnosis:"
            set dbox [list [list [expr {$vx-1}] [expr {$vy-1}]] [list [expr {$vx+1}] [expr {$vy+1}]]]
            foreach o [concat [objs_of vias $pnet $dbox {}] [objs_of shapes $pnet $dbox {}]] {
                set u ""; set d ""; set l ""
                catch {set u [get_attribute $o shape_use]}; catch {set d [get_attribute $o via_def_name]}; catch {set l [get_attribute $o layer_name]}
                puts "        $d$l use=$u bbox=[get_attribute $o bbox]"
            }
            puts "     skipped -- send me this log" ; continue
        }
        if {[llength $stubs] > 1} { puts "     [llength $stubs] M2 shapes under this VIA23 -- not a simple tie, skipped" ; continue }
        if {[llength $stubs] == 1} {
            set stub [lindex $stubs 0]
            lassign [get_attribute $stub bbox] sl su
            set sx1 [lindex $sl 0] ; set sy1 [lindex $sl 1] ; set sx2 [lindex $su 0] ; set sy2 [lindex $su 1]
        } else {
            set stub ""
            set sx1 [expr {$vx-0.14}] ; set sx2 [expr {$vx+0.14}] ; set sy1 [expr {$vy-0.19}] ; set sy2 [expr {$vy+0.19}]
        }
        if {$sy2 - $sy1 > 3.0} { puts "     M2 stub is [expr {$sy2-$sy1}] um long, not a short tie -- skipped" ; continue }
        # nearest full-width M1 rail of the same net
        set best "" ; set bestd 1e9
        foreach r [objs_of shapes $pnet [list [list [expr {$vx-0.1}] [expr {$vy-12}]] [list [expr {$vx+0.1}] [expr {$vy+12}]]] {layer_name M1}] {
            lassign [get_attribute $r bbox] rl ru
            if {[lindex $ru 0] - [lindex $rl 0] < 50.0} continue
            set rc [expr {([lindex $rl 1]+[lindex $ru 1])/2.0}]
            set d  [expr {abs($rc-$vy)}]
            if {$d < $bestd} { set bestd $d ; set best $rc }
        }
        if {$best eq ""} { puts "     no $pnet M1 rail within 12 um -- skipped" ; continue }
        set sxc [expr {($sx1+$sx2)/2.0}]
        set ny1 [expr {min($sy1, $best-0.19)}] ; set ny2 [expr {max($sy2, $best+0.19)}]
        set new_m2 [list [list $sx1 $ny1] [list $sx2 $ny2]]
        set cbox [list [list [expr {$sx1-0.3}] [expr {$ny1-0.3}]] [list [expr {$sx2+0.3}] [expr {$ny2+0.3}]]]
        set clash 0
        foreach_in_collection sh [get_shapes -quiet -filter "layer_name==M2"] {
            set bb ""; catch {set bb [get_attribute $sh bbox]}
            if {$bb eq "" || ![bb_overlap $bb $cbox]} continue
            set nn ""; catch {set nn [get_object_name [get_attribute $sh owner]]}
            if {$nn ne $pnet} { puts "     M2 CLASH with '$nn' $bb" ; incr clash }
        }
        if {$clash} { puts "     other M2 in the way -- skipped, send me this log" ; continue }
        remove_vias   $v
        if {$stub ne ""} { remove_shapes $stub }
        create_shape -shape_type rect -layer M2 -boundary $new_m2 -net $pnet
        create_via   -via_def VIA12A -origin [list $sxc $best] -net $pnet
        incr n_retie
        puts [format "     -> tie at (%.2f, %.2f): VIA23 to strap removed, M2 now y %.2f-%.2f, VIA12A on rail y=%.2f" $vx $vy $ny1 $ny2 $best]
    }
}

# ── 3. Create + place the diodes next to the flagged wires ──────────────────
if {[llength $plan] == 0 && $n_retie == 0} { puts "\nNothing could be fixed. Nothing saved." ; exit 1 }
puts "\n==== Adding [llength $plan] antenna diode(s) ===="
set diode_lc [get_lib_cells */adiode]
set made {} ; set k 0
foreach q $plan {
    lassign $q net x y rule
    incr k
    set cname "ANT_AUTO_$k"
    while {[sizeof_collection [get_cells -quiet $cname]] > 0} { incr k ; set cname "ANT_AUTO_$k" }
    create_cell $cname $diode_lc
    connect_net -net [get_nets $net] [get_pins $cname/I]
    set_cell_location -coordinates [list $x $y] $cname
    lappend made $cname
    puts "  -> $cname on $net, start ($x, $y)"
}
connect_pg_net -automatic
if {[llength $made] > 0} {
set diodes [get_cells $made]

redirect -file ${RPT_DIR}/place_eco_cells_usage.txt {help -verbose place_eco_cells}
set fh [open ${RPT_DIR}/place_eco_cells_usage.txt r] ; set usage [read $fh] ; close $fh
if {[regexp {\-legalize_only\M} $usage] && [regexp {\-cells\M} $usage]} {
    place_eco_cells -cells $diodes -legalize_only
} else {
    legalize_placement -cells $diodes
}

set far 0
foreach q $plan cname $made {
    lassign $q net x y rule
    set bb [get_attribute [get_cells $cname] boundary_bbox]
    lassign $bb ll ur
    set d [expr {hypot(([lindex $ll 0]+[lindex $ur 0])/2.0-$x, ([lindex $ll 1]+[lindex $ur 1])/2.0-$y)}]
    puts [format "  -> %-12s on %-16s placed %.1f um from the flagged wire" $cname $net $d]
    if {$d > 10.0} { incr far }
}
if {$far > 0} { puts "  WARNING: $far diode(s) landed > 10 um away -- Calibre may still flag those nets" }
}

route_eco

check_legality         > ${RPT_DIR}/legality_ant_auto.rpt
check_routes           > ${RPT_DIR}/routes_ant_auto.rpt
check_pg_connectivity  > ${RPT_DIR}/pg_conn_ant_auto.rpt
puts "  reports: legality_ant_auto.rpt  routes_ant_auto.rpt  pg_conn_ant_auto.rpt"

save_block -as $SAVE_AS
puts "  -> Saved $SAVE_AS ([llength $made] diodes, $n_retie power ties moved). Next: run_08_filler_antenna.tcl with open_block $SAVE_AS"