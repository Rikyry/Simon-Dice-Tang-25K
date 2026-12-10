cd [file dirname [file normalize [info script]]]
open_project Memoria_Crono.gprj
set_option -top_module simon_top
set_option -verilog_std v2001
set_option -output_base_name Memoria_Crono
set_option -gen_text_timing_rpt 1
set_option -use_cpu_as_gpio 1
set_option -use_sspi_as_gpio 1
run all
exit
