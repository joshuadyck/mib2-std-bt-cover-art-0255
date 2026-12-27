#!/bin/ksh
# Undo of step 3: writes the module program saved on this card (btcover_module/undo_program_*.bin) back.
# 10 to 14 minutes. Do not switch off and do not take the card out.
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_module" ] || CARD=/media/mp000
i=$CARD
export i
ksh $CARD/btcover_module_run.sh restore
exit 0
