#!/bin/bash
set -eo pipefail
test -d /.snapshots/today && {
    btrfs subvolume delete /.snapshots/yesterday
    mv /.snapshots/today /.snapshots/yesterday
}
btrfs subvolume snapshot -r /home /.snapshots/today
