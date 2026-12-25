#!/bin/sh
# Speaks the lines of the townsfolk with CMU Flite (free voices) and roughs them up with sox.
# Needs: apt install flite sox      Run: sh tools/art/voices.sh
cd "$(dirname "$0")/../.." || exit 1
OUT=assets/audio/voices
T=$(mktemp -d)
# Affy: nasal, slow drawl.
flite -voice rms --setf duration_stretch=1.18 --setf int_f0_target_mean=128 --setf int_f0_target_stddev=26 \
	-t "I know, whuts wrong with it. It ain't got no gas in it!" -o "$T/a.wav"
sox "$T/a.wav" -r 44100 "$OUT/affy.wav" pitch 130 equalizer 1250 1.2q 7 bass -5 overdrive 4 10 norm -2 pad 0 0.1
# This Old Man: low, slow and shaky.
flite -voice awb --setf duration_stretch=1.4 --setf int_f0_target_mean=95 --setf int_f0_target_stddev=14 \
	-t "Have you met, my wife?" -o "$T/o.wav"
sox "$T/o.wav" -r 44100 "$OUT/old_man.wav" pitch -170 tremolo 6.5 32 equalizer 900 1q 3 treble -4 norm -2 pad 0 0.1
# Big Moist: deep, wet, out of breath, done with it.
flite -voice kal16 --setf duration_stretch=1.22 --setf int_f0_target_mean=82 --setf int_f0_target_stddev=20 \
	-t "Games over. I quit! I am, A F K." -o "$T/m.wav"
sox "$T/m.wav" -r 44100 "$OUT/moist.wav" pitch -260 bass 7 equalizer 500 1q 4 overdrive 6 12 treble -3 norm -2 pad 0 0.1
# Bunny Lady: warm, quick and dead serious.
flite -voice slt --setf duration_stretch=1.06 --setf int_f0_target_mean=168 --setf int_f0_target_stddev=38 \
	-t "Make sure, you get your bunny rabbits! and flock cameras, installed." -o "$T/b.wav"
sox "$T/b.wav" -r 44100 "$OUT/bunny.wav" pitch -150 bass 4 equalizer 2600 1q 3 norm -2 pad 0 0.1
# TDOG: big, jolly, selling it.
flite -voice rms --setf duration_stretch=1.16 --setf int_f0_target_mean=112 --setf int_f0_target_stddev=40 \
	-t "I got beans! Greens! Potato! Tomato!" -o "$T/t.wav"
sox "$T/t.wav" -r 44100 "$OUT/tdog.wav" pitch -210 bass 6 equalizer 700 1q 3 overdrive 3 8 norm -2 pad 0 0.1
# Rick: smooth, loud, already leaving.
flite -voice rms --setf duration_stretch=1.05 --setf int_f0_target_mean=122 --setf int_f0_target_stddev=48 \
	-t "Get out! The jam!" -o "$T/r.wav"
sox "$T/r.wav" -r 44100 "$OUT/rick.wav" pitch -60 bass 4 equalizer 1800 1q 4 overdrive 5 10 reverb 12 norm -2 pad 0 0.15
# Lapper: awake since Tuesday, friendly about it, already looking past you.
flite -voice kal16 --setf duration_stretch=1.02 --setf int_f0_target_mean=112 --setf int_f0_target_stddev=46 \
	-t "Ticket closed. Next!" -o "$T/l.wav"
sox "$T/l.wav" -r 44100 "$OUT/lapper.wav" pitch 70 equalizer 2300 1.1q 4 bass 2 overdrive 2 6 norm -2 pad 0 0.15
# The phone booths. Somebody is always on the line.
call() {   # name, voice, stretch, pitch, words, sox effects...
	n=$1; v=$2; st=$3; p=$4; w=$5; shift 5
	flite -voice "$v" --setf duration_stretch="$st" --setf int_f0_target_mean="$p" --setf int_f0_target_stddev=12 -t "$w" -o "$T/p.wav"
	sox "$T/p.wav" -r 44100 "$T/q.wav" "$@" highpass 420 lowpass 2900 overdrive 8 0 norm -4 pad 0.5 0.5
	sox "$T/q.wav" -p synth whitenoise vol 0.02 | sox -m "$T/q.wav" -p "$OUT/$n.wav" highpass 400 lowpass 3200 norm -4
}
call phone_1 slt 1.12 172 "This is a recorded message. Everything, is fine. Please, do not look at the wheel."
call phone_2 awb 1.5 80 "I can see you. You are standing at the phone. I am standing, behind it." pitch -260 tremolo 5 40
call phone_3 slt 1.28 150 "Hi honey. I am running late again. Leave the porch light on for me, okay?" pitch -80
call phone_4 kal16 1.1 104 "Thank you, for calling the county. All of our operators, are currently outside. They would like, to come in."
call phone_5 rms 1.2 110 "Hey. Whoever this is. If you pick up, it means somebody is still out there. So, keep going. Okay? Keep going."
rm -r "$T"
