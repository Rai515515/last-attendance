#!/usr/bin/env bash
# Synthesizes the ambience beds and the sound effects that have no CC0 recording.
# Everything here is generated from math/noise by ffmpeg, so it is original work released as CC0.
# Run from the project root:  bash tools/make_audio.sh
set -euo pipefail
cd "$(dirname "$0")/.."
A=audio/amb; S=audio/sfx
mkdir -p $A $S
ENC="-c:a libvorbis -q:a 3 -ac 1 -ar 44100"
F="ffmpeg -y -loglevel error"

# ---- ambience (loopable, quiet) ------------------------------------------------
# fluorescent tube hum: 100 Hz mains-hum family + a trace of hiss (integer cycles over 10 s => seamless)
$F -f lavfi -i "sine=f=100:d=10" -f lavfi -i "sine=f=200:d=10" -f lavfi -i "sine=f=300:d=10" -f lavfi -i "sine=f=400:d=10" \
   -f lavfi -i "anoisesrc=d=10:c=pink:a=0.02:r=44100" \
   -filter_complex "[0][1][2][3][4]amix=inputs=5:weights=1 0.55 0.3 0.12 0.4:normalize=0,volume=0.5" $ENC $A/hum.ogg

# distant night: far traffic (slow swells of low brown noise) + crickets
$F -f lavfi -i "anoisesrc=d=16:c=brown:a=0.5:r=44100" \
   -f lavfi -i "aevalsrc='0.10*sin(2*PI*4300*t)*pow(max(0,sin(2*PI*26*t)),2)*gt(sin(2*PI*0.5*t),0.1)+0.07*sin(2*PI*5100*t)*pow(max(0,sin(2*PI*31*t)),2)*gt(sin(2*PI*0.37*t+1),0.2)':s=44100:d=16" \
   -filter_complex "[0]lowpass=f=350,tremolo=f=0.125:d=0.7,volume=0.9[a];[1]highpass=f=2500[b];[a][b]amix=inputs=2:normalize=0,volume=0.8" $ENC $A/night.ogg

# faint rain
$F -f lavfi -i "anoisesrc=d=12:c=pink:a=0.6:r=44100" \
   -filter_complex "[0]highpass=f=700,lowpass=f=7500,tremolo=f=0.25:d=0.25,volume=0.35" $ENC $A/rain.ogg

# ---- sound effects -------------------------------------------------------------
# paper pick-up: short crinkle
$F -f lavfi -i "anoisesrc=d=0.4:c=white:a=0.8:r=44100" \
   -af "highpass=f=1800,lowpass=f=9000,tremolo=f=34:d=0.9,afade=t=in:d=0.02,afade=t=out:st=0.15:d=0.25,volume=0.8" $ENC $S/paper_pickup.ogg
# paper unfold: slower, longer crinkle
$F -f lavfi -i "anoisesrc=d=0.8:c=pink:a=0.9:r=44100" \
   -af "highpass=f=1200,lowpass=f=8000,tremolo=f=15:d=0.95,afade=t=in:d=0.08,afade=t=out:st=0.4:d=0.4,volume=0.8" $ENC $S/paper_unfold.ogg
# register page flip: swish + soft tick
$F -f lavfi -i "anoisesrc=d=0.45:c=white:a=0.8:r=44100" \
   -af "highpass=f=900,lowpass=f=6000,afade=t=in:d=0.18,afade=t=out:st=0.22:d=0.22,volume=0.7" $ENC $S/page_flip.ogg
# tube-light flicker: short electrical buzz
$F -f lavfi -i "aevalsrc='(0.5*sin(2*PI*100*t)+0.3*sin(2*PI*200*t)+0.2*sin(2*PI*700*t))*(0.6+0.4*random(0))':s=44100:d=0.16" \
   -af "afade=t=in:d=0.005,afade=t=out:st=0.1:d=0.06,volume=0.6" $ENC $S/tube_flicker.ogg
# tube-light power-down buzz (used in the blackout): pitch falls away
$F -f lavfi -i "aevalsrc='(0.55*sin(2*PI*(120-90*t)*t)+0.25*sin(2*PI*(240-180*t)*t)+0.15*(random(0)-0.5))*exp(-2.2*t)':s=44100:d=0.7" \
   -af "afade=t=in:d=0.004,volume=0.9" $ENC $S/tube_blackout.ogg
# tube-light pop (relight): click + thump
$F -f lavfi -i "aevalsrc='(0.9*(random(0)-0.5)*exp(-90*t)+0.6*sin(2*PI*70*t)*exp(-14*t)+0.25*sin(2*PI*100*t)*exp(-5*t))':s=44100:d=0.4" \
   -af "volume=1.0" $ENC $S/tube_pop.ogg
# chair creak: wobbling squeak
$F -f lavfi -i "aevalsrc='(0.35*sin(2*PI*(520+90*sin(2*PI*9*t))*t)+0.12*(random(0)-0.5))*pow(sin(PI*t/0.9),2)':s=44100:d=0.9" \
   -af "lowpass=f=2600,volume=0.8" $ENC $S/chair_creak.ogg
# door creak (layered under a CC0 wood latch click when mixing door_open)
$F -f lavfi -i "aevalsrc='(0.4*sin(2*PI*(210+70*sin(2*PI*5*t)+120*t)*t)+0.15*(random(0)-0.5))*pow(sin(PI*t/0.9),1.5)':s=44100:d=0.9" \
   -af "lowpass=f=1800,volume=0.7" $ENC $S/_door_creak.ogg
