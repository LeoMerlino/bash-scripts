#!/bin/bash
# shellcheck disable=SC2012
set -eo pipefail
today=$(date '+%a, %d of %b')
filename=$today
recordings_dir=/run/media/leo/DATA/recordings
counter=1

test -d "$recordings_dir" || {
    echo "Recordings directory not found"
    exit 1
}

[[ "$1" = "snap" ]] && {
    shopt -s lastpipe
    trap 'notify-send -a "Recording save failed" "Failed to save recording"' ERR
    time_range="$(date -d '4 minutes ago' '+%-l:%M%p') to $(date '+%-l:%M%p')"
    default_name_mic="$recordings_dir/Microphone — $time_range — $today.opus"
    default_name_sys="$recordings_dir/System Audio — $time_range — $today.opus"
    original_file_mic=$(</tmp/record-script/microphone)
    original_file_sys=$(</tmp/record-script/system-audio)
    time_to_save="$(kdialog --inputbox "Enter time in minutes to save:" "2")"
    time_to_save="$((time_to_save * 60))"

    (
        (
            inotifywait -e modify "$original_file_mic" -q
            sleep 1
            ffmpeg -y -nostdin -sseof -"$time_to_save" -i "$original_file_mic" -c copy "$default_name_mic"
        ) &
        (
            inotifywait -e modify "$original_file_sys" -q
            sleep 1
            ffmpeg -y -nostdin -sseof -"$time_to_save" -i "$original_file_sys" -c copy "$default_name_sys"
        ) &
        wait
    ) &
    ffmpeg_watcher_pid=$!
    choice="$(kdialog --radiolist 'Pick streams to save' sys 'System audio' off mic 'Microphone' off both 'Both' on)"
    custom_name="$(kdialog --inputbox 'Enter recording description')"
    custom_name=${custom_name//\//_}
    custom_name="$(printf '%s' "$custom_name" | LC_ALL=C tr -d '[:cntrl:]')"
    wait "$ffmpeg_watcher_pid" || :
    test "$choice" = "mic" && {
        test "$custom_name" && mv -v "$default_name_mic" "$recordings_dir/$custom_name — Microphone.opus"
        rm -v "$default_name_sys"
    }
    test "$choice" = "sys" && {
        test "$custom_name" && mv -v "$default_name_sys" "$recordings_dir/$custom_name — System Audio.opus"
        rm -v "$default_name_mic"
    }
    test "$choice" = "both" && {
        test "$custom_name" && mv -v "$default_name_mic" "$recordings_dir/$custom_name — Microphone.opus"
        test "$custom_name" && mv -v "$default_name_sys" "$recordings_dir/$custom_name — System Audio.opus"
    }
    test "$(notify-send --action 'Show in folder' -a Success "Saved" -i emblem-checked)" = "1" && dolphin "$recordings_dir"
    exit 0
}

while :; do
    [ -f "$recordings_dir/Microphone — $filename.opus" ] || break
    filename="$today"-$counter
    ((counter++))
done
microphone_filename="$recordings_dir/Microphone — $filename.opus"
sys_filename="$recordings_dir/System Audio — $filename.opus"

trap 'notify-send -a "Recording failed" "One or more recording processes failed"; kill $mic_pid $sys_pid ||: ; exit 1' ERR
cleanup() {
    trap - EXIT TERM INT ERR
    kill -TERM "$mic_pid" "$sys_pid" || :
    wait "$mic_pid" "$sys_pid" || :
}
trap cleanup EXIT
trap 'cleanup; exit 0' TERM
trap 'cleanup; exit 130' INT

ffmpeg -hide_banner \
    -nostdin \
    -v error \
    -f pulse \
    -i easyeffects_source \
    -c libopus \
    -b:a 32000 \
    -ac 1 \
    -frame_duration 60 \
    -application voip \
    -apply_phase_inv 0 \
    "$microphone_filename" &

mic_pid=$!

ffmpeg -hide_banner \
    -nostdin \
    -v error \
    -f pulse \
    -i easyeffects_sink.monitor \
    -c:a libopus \
    -b:a 96k \
    -application audio \
    "$sys_filename" &

sys_pid=$!

mkdir -p /tmp/record-script
echo "$microphone_filename" >/tmp/record-script/microphone
echo "$sys_filename" >/tmp/record-script/system-audio
set -x
wait "$mic_pid"
wait "$sys_pid"
