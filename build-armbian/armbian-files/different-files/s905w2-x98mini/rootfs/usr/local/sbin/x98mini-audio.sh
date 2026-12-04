#!/bin/sh
# Playback routing:
#   device 0 (FRDDR_A) -> TDMOUT_C -> TOACODEC -> internal codec -> 3.5mm AV jack
#   device 1 (FRDDR_B) -> TDMOUT_B -> TOHDMITX -> HDMI
i=0
while [ ! -d /proc/asound/card0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
C="amixer -c 0 -q sset"
for d in A B; do
  $C "FRDDR_$d SINK 1 SEL" 'OUT 0'
  $C "FRDDR_$d SINK 2 SEL" 'OUT 1'
  $C "FRDDR_$d SINK 3 SEL" 'OUT 2'
done
# AV jack
$C 'FRDDR_A SRC 3 EN' on
$C 'TDMOUT_C SRC SEL' 'IN 0'
$C 'TOACODEC SRC' 'I2S C'
$C 'TOACODEC OUT EN' on
$C 'ACODEC' 100% on
# HDMI
$C 'FRDDR_B SRC 2 EN' on
$C 'TDMOUT_B SRC SEL' 'IN 1'
$C 'TOHDMITX I2S SRC' 'I2S B'
$C 'TOHDMITX' on
exit 0
