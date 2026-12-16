# Copyright 2026 X-HEEP contibutors
# Solderpad Hardware License, Version 2.1, see LICENSE.md for details.
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1

# Generates the Xilinx memory IPs instantiated by rtl/sram_wrapper.sv, shared
# by every board. The IP depends on the device family of the current project:
# Versal devices have no Block Memory Generator (blk_mem_gen) and use the
# Embedded Memory Generator (emb_mem_gen) instead. Both expose the same ports
# (clka, ena, wea, addra, dina, douta).

set xheep_part [get_property PART [current_project]]
set xheep_is_versal [string match -nocase "*versal*" [get_property ARCHITECTURE [get_parts $xheep_part]]]

puts "generate_sram: part $xheep_part, using [expr {$xheep_is_versal ? "emb_mem_gen" : "blk_mem_gen"}]"

proc xheep_create_sram_ip {ipName depth} {
  global xheep_is_versal

  if {$xheep_is_versal} {
    create_ip -name emb_mem_gen -vendor xilinx.com -library ip -version 1.0 -module_name $ipName

    set cfg {
      CONFIG.USE_MEMORY_BLOCK     {Stand_Alone}
      CONFIG.MEMORY_TYPE          {Single_Port_RAM}
      CONFIG.ENABLE_32BIT_ADDRESS {false}
      CONFIG.WRITE_DATA_WIDTH_A   {32}
      CONFIG.READ_DATA_WIDTH_A    {32}
      CONFIG.ENABLE_BYTE_WRITES_A {true}
      CONFIG.BYTE_WRITE_WIDTH_A   {8}
      CONFIG.WRITE_MODE_A         {WRITE_FIRST}
      CONFIG.READ_LATENCY_A       {1}
      CONFIG.ALGORITHM            {Minimum_Area}
      CONFIG.MEMORY_PRIMITIVE     {AUTO}
    }
    dict set cfg CONFIG.MEMORY_DEPTH $depth
  } else {
    create_ip -name blk_mem_gen -vendor xilinx.com -library ip -version 8.4 -module_name $ipName

    set cfg {
      CONFIG.Enable_32bit_Address                       {false}
      CONFIG.Use_Byte_Write_Enable                      {true}
      CONFIG.Byte_Size                                  {8}
      CONFIG.Algorithm                                  {Minimum_Area}
      CONFIG.Primitive                                  {2kx9}
      CONFIG.Write_Width_A                              {32}
      CONFIG.Read_Width_A                               {32}
      CONFIG.Enable_A                                   {Use_ENA_Pin}
      CONFIG.Write_Width_B                              {32}
      CONFIG.Read_Width_B                               {32}
      CONFIG.Register_PortA_Output_of_Memory_Primitives {false}
      CONFIG.Use_RSTA_Pin                               {false}
      CONFIG.EN_SAFETY_CKT                              {false}
    }
    dict set cfg CONFIG.Write_Depth_A $depth
  }

  set_property -dict $cfg [get_ips $ipName]

  if {$xheep_is_versal} {
    generate_target {instantiation_template} [get_ips $ipName]
  }

  create_ip_run [get_ips $ipName]
}

<%
  base_peripheral_domain = xheep.get_base_peripheral_domain()
  if base_peripheral_domain.contains_peripheral('w25q128jw_controller'):
    w25 = base_peripheral_domain.get_peripheral('w25q128jw_controller')
    cache = w25.get_cache()
  else:
    cache = 0

  # (IP name, depth in 32-bit words)
  srams = [(f"xilinx_mem_gen_{n}", n) for n in xheep.memory_ss().iter_bank_numwords()]
  if cache:
    srams.append(("xilinx_mem_gen_llc_cache", 4096))
%>
% for name, depth in srams:
xheep_create_sram_ip ${name} ${depth}
% endfor

launch_runs -jobs 8${"".join(f" {name}_synth_1" for name, _ in srams)}

% for name, _ in srams:
wait_on_run ${name}_synth_1
% endfor
