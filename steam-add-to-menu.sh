#!/bin/bash

info() {
    echo -e "\033[38;5;14m\033[1m[INFO] $1\033[0m"
}

err() {
    echo -e "\033[38;5;196m\033[1m[ERROR] $1\033[0m"
    return 1
}

warn() {
    echo -e "\033[38;5;202m\033[1m[WARNING] $1\033[0m"
}

if [ "$(id -u)" -eq 0 ]; then
    err "This script must run as a normal user, not root."
    exit 1
fi

test -d "$HOME/.steam/root/appcache/librarycache/" || { err "Steam library cache not found, is Steam installed?"; exit 1; }

if ! command -v inotifywait &> /dev/null; then
    err "inotify-tools is not installed. Install it and try again."
    exit 1
fi
if ! command -v magick &> /dev/null; then
    err "imagemagick is not installed. Install it and try again."
    exit 1
fi
cd $HOME/Desktop
info "Ready to start adding .desktop entries"
info "For each steam game you want to add to your applications menu,"
info "right-click in Steam -> Manage -> Add desktop shortcut"
info "Games will automatically be added to your applications menu"

add_entry() {
    local FILE=$1 NAME ID ICON DEFAULT_ICON=0
    info "New .desktop file detected: $FILE"
    NAME=$(grep -Po '(?<=Name=).+' "$FILE")
    if [ -z "$NAME" ]; then
        err "Failed to add entry for $FILE, no name found."
        return 1
    fi
    ID=$(grep -Po '(?<=steam://rungameid/)\d+' "$FILE")
    if [ -z "$ID" ]; then
        err "Failed to add entry for $FILE, no ID found."
        return 1
    fi
    info "Game Name: $NAME"
    info "Game ID: $ID"
    ICON=$(find $HOME/.steam/root/appcache/librarycache/$ID/ -type f -regextype posix-extended -regex '.*/[a-z0-9]{40}\.jpg' 2>/dev/null)
    if [ -z "$ICON" ]; then
        warn "No icon found for $NAME (ID: $ID), using default icon."
        ICON="/usr/share/icons/hicolor/32x32/apps/steam.png"
        DEFAULT_ICON=1
    fi

    info "Copying icon to $HOME/.local/share/icons/32x32/apps/..."
    mkdir -p "$HOME/.local/share/icons/hicolor/32x32/apps"
    [ "$DEFAULT_ICON" -eq 0 ] && magick "$ICON" "$HOME/.local/share/icons/hicolor/32x32/apps/steam_icon_$ID.png"
    info "Moving .desktop to $HOME/.local/share/applications/..."
    if [ "$DEFAULT_ICON" -eq 0 ]; then
        sed -i "s/Icon=steam/Icon=steam_icon_$ID/" "$FILE"
    else
        sed -i "s/Icon=/Icon=steam/" "$FILE"
    fi
    mv -v "$FILE" "$HOME/.local/share/applications/$NAME.desktop"
    info "Finished adding entry for $NAME (ID: $ID)"
}

inotifywait -q -e close_write $HOME/Desktop/ --include '.+\.desktop' -m --format="%f" | while read -r FILE; do
    add_entry "$FILE" || warn "Process failed, not a valid steam game?"
done
