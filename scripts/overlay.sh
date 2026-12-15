#!/usr/bin/env bash
# يركّب اللوجو وكروت Like/Subscribe على أي فيديو 1080x1920 بالمقاسات المعتمدة.
# usage: scripts/overlay.sh base.mp4 out.mp4
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SPEC="$KIT/specs.json"
IN="${1:?usage: overlay.sh base.mp4 out.mp4}"
OUT="${2:?usage: overlay.sh base.mp4 out.mp4}"
BUILD="$KIT/build"
mkdir -p "$BUILD"

# ألفا نضيفة من الصور المعتمدة (تتعمل مرة واحدة)
[ -f "$BUILD/like.png" ] || python3 "$KIT/scripts/alpha_from_black.py" "$KIT/assets/like-card.jpg" "$BUILD/like.png" >/dev/null
[ -f "$BUILD/subscribe.png" ] || python3 "$KIT/scripts/alpha_from_black.py" "$KIT/assets/subscribe-card.jpg" "$BUILD/subscribe.png" >/dev/null

j() { jq -r "$1" "$SPEC"; }
FPS=$(j .frame.fps)
LOGO_X=$(j .logo.x); LOGO_Y=$(j .logo.y); LOGO_W=$(j .logo.width)
LX=$(j .cards.like.x); LY=$(j .cards.like.y); LW=$(j .cards.like.width)
LS=$(j .cards.like.start_s); LD=$(j .cards.like.duration_s)
SX=$(j .cards.subscribe.x); SY=$(j .cards.subscribe.y); SW=$(j .cards.subscribe.width)
SS=$(j .cards.subscribe.start_s); SD=$(j .cards.subscribe.duration_s)
AMP=$(j .float.amplitude_px); PER=$(j .float.period_s)
LE=$(python3 -c "print($LS + $LD)")
SE=$(python3 -c "print($SS + $SD)")
PRESET="${PRESET:-medium}"

ffmpeg -hide_banner -y -i "$IN" \
  -loop 1 -i "$BUILD/like.png" \
  -loop 1 -i "$BUILD/subscribe.png" \
  -loop 1 -i "$KIT/assets/logo-esraa.png" \
  -filter_complex "\
[0:v]fps=$FPS,format=rgba[base];\
[3:v]scale=$LOGO_W:-1[logo];\
[base][logo]overlay=x=$LOGO_X:y=$LOGO_Y[b1];\
[1:v]scale=$LW:-1[like];\
[b1][like]overlay=x=$LX:y='$LY+$AMP*sin(2*PI*(t-$LS)/$PER)':enable='between(t,$LS,$LE)'[b2];\
[2:v]scale=$SW:-1[sub];\
[b2][sub]overlay=x=$SX:y='$SY+$AMP*sin(2*PI*(t-$SS)/$PER)':enable='between(t,$SS,$SE)'[v]" \
  -map "[v]" -map 0:a? -shortest \
  -c:v libx264 -pix_fmt yuv420p -crf 18 -preset "$PRESET" -c:a copy "$OUT"
