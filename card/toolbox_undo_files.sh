#!/bin/ksh
# Undo of step 2: the old screen, receiver and start script come back. The Bluetooth module is not touched.
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_files" ] || CARD=/media/mp000
i=$CARD
MODE=undo
SQUARE=no
export i MODE SQUARE
ksh $CARD/toolbox_btcover_files.sh
exit 0
