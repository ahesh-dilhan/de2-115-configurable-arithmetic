# DE2-115 User Manual Tables 4-1..4-5.
# Assumes default JP6=3.3V and JP7=2.5V (manual Tables 4-8 and 4-11).
# HEX3[2..6], HEX4..HEX6, HEX7[0..5] depend on JP6.
# HEX7[6] belongs to a fixed 3.3V bank.
set_location_assignment PIN_Y2 -to CLOCK_50
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to CLOCK_50
foreach {port pins} {
    KEY {M23 M21 N21 R24}
    SW {AB28 AC28 AC27 AD27 AB27 AC26 AD26 AB26 AC25 AB25 AC24 AB24 AB23 AA24 AA23 AA22 Y24 Y23}
    LEDR {G19 F19 E19 F21 F18 E18 J19 H19 J17 G17 J15 H16 J16 H17 F15 G15 G16 H15}
    LEDG {E21 E22 E25 E24 H21 G20 G22 G21 F17}
    HEX0 {G18 F22 E17 L26 L25 J22 H22}
    HEX1 {M24 Y22 W21 W22 W25 U23 U24}
    HEX2 {AA25 AA26 Y25 W26 Y26 W27 W28}
    HEX3 {V21 U21 AB20 AA21 AD24 AF23 Y19}
    HEX4 {AB19 AA19 AG21 AH21 AE19 AF19 AE18}
    HEX5 {AD18 AC18 AB18 AH19 AG19 AF18 AH18}
    HEX6 {AA17 AB16 AA16 AB17 AB15 AA15 AC17}
    HEX7 {AD17 AE17 AG17 AH17 AF17 AG18 AA14}
} {
    set index 0
    foreach pin $pins {
        set signal [format {%s[%d]} $port $index]
        set_location_assignment PIN_$pin -to $signal
        set_instance_assignment -name IO_STANDARD "2.5 V" -to $signal
        incr index
    }
}
for {set digit 3} {$digit<8} {incr digit} {
    set first_segment 0
    if {$digit==3} {set first_segment 2}
    for {set segment $first_segment} {$segment<7} {incr segment} {
        set signal [format {HEX%d[%d]} $digit $segment]
        set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $signal
    }
}
