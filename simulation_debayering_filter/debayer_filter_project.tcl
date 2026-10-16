# *****************************************************************************************
# Portable Vivado Project Creator - Debayering Filter
# *****************************************************************************************

# Ορισμός του φακέλου όπου βρίσκεται το script ως αφετηρία
set origin_dir "."
set _xil_proj_name_ "debayering_filter"

# Δημιουργία του Project στον φάκελο "debayering_filter"
create_project -force ${_xil_proj_name_} ./${_xil_proj_name_} -part xc7z010clg400-1

# Ρυθμίσεις Project (Board: ZYBO)
set obj [current_project]
set_property -name "board_part" -value "digilentinc.com:zybo:part0:2.0" -objects $obj
set_property -name "target_language" -value "VHDL" -objects $obj
set_property -name "enable_vhdl_2008" -value "1" -objects $obj

# 1. Προσθήκη VHDL αρχείων από τον φάκελο src
if {[string equal [get_filesets -quiet sources_1] ""]} {
  create_fileset -srcset sources_1
}
add_files -norecurse -fileset [get_filesets sources_1] [glob ${origin_dir}/src/*.vhd]

# Ορισμός του processing.vhd ως VHDL-2008
set_property file_type {VHDL 2008} [get_files *processing.vhd]

# 2. Προσθήκη του IP (FIFO) - Πολύ σημαντικό!
add_files -norecurse -fileset [get_filesets sources_1] [glob ${origin_dir}/src/ip/fifo_generator_0/*.xci]

# 3. Προσθήκη του Testbench από τον φάκελο tb
if {[string equal [get_filesets -quiet sim_1] ""]} {
  create_fileset -simset sim_1
}
add_files -norecurse -fileset [get_filesets sim_1] [glob ${origin_dir}/tb/*.vhd]

# 4. Προσθήκη των αρχείων δεδομένων (input.txt) για την προσομοίωση
# Αυτό θα τα εμφανίσει στο Vivado κάτω από το Simulation Sources
add_files -norecurse -fileset [get_filesets sim_1] [glob ${origin_dir}/data/*.txt]

# Ορισμός Top Modules
set_property "top" "debayering_filter" [get_filesets sources_1]
set_property "top" "debayering_filter_tb" [get_filesets sim_1]

puts "INFO: Project ${_xil_proj_name_} created successfully from portable paths!"
