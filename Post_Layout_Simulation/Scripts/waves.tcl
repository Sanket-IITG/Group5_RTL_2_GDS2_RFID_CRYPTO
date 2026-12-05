# =============================================================================
# waves.tcl
# Xcelium SimVision waveform-database setup, passed to xrun via -input.
# Opens a waveform database and probes every signal in every scope (DUT and
# testbench alike) so you can browse anything after the fact in SimVision --
# for a project this size, "probe everything" is simpler and safer than
# hand-picking signals up front and discovering later you missed one.
#
# NOTE: I don't have access to a real Xcelium/SimVision installation to
# confirm this runs verbatim on your site's tool version -- this follows the
# standard Cadence `database`/`probe` Tcl command pattern, but if your site
# uses a different flow (e.g. .trn/.dsn conventions, a wrapper script, a
# different default database format), treat this as a starting point and
# check `xrun -help`, `man xrun`, or your site's setup docs.
# =============================================================================

database -open waves -shm -default
probe -create -all -depth all -database waves

run
exit
