#!/bin/ksh
# Step 1 of 3, MST2_EU_VW_PQ_P0255T: look at the Bluetooth module. Writes nothing to the unit or the module.
# Restart the unit afterwards (Bluetooth is off until then).
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_module" ] || CARD=/media/mp000
i=$CARD
export i
ksh $CARD/btcover_module_run.sh info
exit 0
