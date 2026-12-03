onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /tb_display/clock
add wave -noupdate /tb_display/reset_n
add wave -noupdate /tb_display/char0
add wave -noupdate /tb_display/char1
add wave -noupdate /tb_display/char2
add wave -noupdate /tb_display/char3
add wave -noupdate /tb_display/a
add wave -noupdate /tb_display/b
add wave -noupdate /tb_display/c
add wave -noupdate /tb_display/d
add wave -noupdate /tb_display/e
add wave -noupdate /tb_display/f
add wave -noupdate /tb_display/g
add wave -noupdate /tb_display/dp
add wave -noupdate /tb_display/an0
add wave -noupdate /tb_display/an1
add wave -noupdate /tb_display/an2
add wave -noupdate /tb_display/an3
add wave -noupdate /tb_display/show_value/leftmost
add wave -noupdate /tb_display/show_value/next_char
add wave -noupdate /tb_display/show_value/next_char2
add wave -noupdate /tb_display/show_value/rightmost
add wave -noupdate /tb_display/show_value/label
add wave -noupdate /tb_display/uut/clock
add wave -noupdate /tb_display/uut/reset_n
add wave -noupdate /tb_display/uut/char0
add wave -noupdate /tb_display/uut/char1
add wave -noupdate /tb_display/uut/char2
add wave -noupdate /tb_display/uut/char3
add wave -noupdate /tb_display/uut/a
add wave -noupdate /tb_display/uut/b
add wave -noupdate /tb_display/uut/c
add wave -noupdate /tb_display/uut/d
add wave -noupdate /tb_display/uut/e
add wave -noupdate /tb_display/uut/f
add wave -noupdate /tb_display/uut/g
add wave -noupdate /tb_display/uut/dp
add wave -noupdate /tb_display/uut/an0
add wave -noupdate /tb_display/uut/an1
add wave -noupdate /tb_display/uut/an2
add wave -noupdate /tb_display/uut/an3
add wave -noupdate /tb_display/uut/phase
add wave -noupdate /tb_display/uut/divider
add wave -noupdate /tb_display/uut/selected_char
add wave -noupdate /tb_display/uut/seg_n
add wave -noupdate /tb_display/uut/decoder/char_in
add wave -noupdate /tb_display/uut/decoder/seg_n
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {385000 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {384500 ps} {385500 ps}
