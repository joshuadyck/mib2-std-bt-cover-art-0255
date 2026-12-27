#!/bin/ksh
# Step 2 of 3, MST2_EU_VW_PQ_P0255T: screen and receiver. The Bluetooth module is not touched.
# Run 1 installs. Restart. Run 2 (same file) makes it permanent. Without run 2 the 4th start uses the old files again.
# The receiver file is checked first: on any other software version this stops before anything is changed.
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_files" ] || CARD=/media/mp000
i=$CARD
SQUARE=no
MODE=
export i SQUARE MODE
X=$BTCOVER_TEST_ROOT
D=$CARD/btcover_files
T=$X/tmp/hmipatch.pre
A=$X/tsd/bin/wirelessadapter/tsd.mibstd2.system.wirelessadapter.main
if [ ! -s $D/hmipatch ] || [ ! -s $D/patches/adapter_eu0255nav.btp ]; then echo "ERROR: files are missing on the card."; echo "Nothing changed."; exit 0; fi
if [ -n "$BTCOVER_TEST_TOOL" ]; then cp $BTCOVER_TEST_TOOL $T; else cp $D/hmipatch $T; fi
chmod 755 $T
$T check $A $D/patches/adapter_eu0255nav.btp > /dev/null 2>&1
c=$?
if [ $c != 0 ] && [ $c != 3 ]; then   # the receiver with log (toolbox_5_log.sh) counts as installed
	$T check $A $D/patches/adapter_eu0255nav_log.btp > /dev/null 2>&1
	[ $? = 3 ] && c=3
fi
if [ $c != 0 ] && [ $c != 3 ]; then
	echo "STOPPED: the wireless program of this unit is"
	echo "not the one from version 0255 (code $c)."
	echo "Nothing changed."
	rm -f $T
	exit 0
fi
ksh $CARD/toolbox_btcover_files.sh
$T check $A $D/patches/adapter_eu0255nav.btp > /dev/null 2>&1
c=$?
if [ $c != 0 ] && [ $c != 3 ]; then   # the receiver with log (toolbox_5_log.sh) counts as installed
	$T check $A $D/patches/adapter_eu0255nav_log.btp > /dev/null 2>&1
	[ $? = 3 ] && c=3
fi
rm -f $T
if [ $c != 3 ]; then
	echo "ATTENTION: the receiver is NOT installed."
	echo "No cover will show. Run toolbox_undo_files.sh"
	echo "and send the records (btcover_files/*.txt)."
fi
exit 0
