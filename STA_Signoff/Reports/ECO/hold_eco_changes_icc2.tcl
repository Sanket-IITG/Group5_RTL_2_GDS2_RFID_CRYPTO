###############################################################################
# Change list, formatted for IC Compiler
#
# 
#
###############################################################################
current_instance
insert_buffer [get_pins {oversampler_inst/sync_0_reg/D}] buffd1 -new_net_names {net_PTECO_HOLD_NET1} -new_cell_names {U_PTECO_HOLD_BUF1}
insert_buffer [get_pins {rst_sync_1_reg/D}] buffd1 -new_net_names {net_PTECO_HOLD_NET2} -new_cell_names {U_PTECO_HOLD_BUF2}
