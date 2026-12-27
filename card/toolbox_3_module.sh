#!/bin/ksh
# Step 3 of 3, MST2_EU_VW_PQ_P0255T: writes cover support into the Bluetooth module (10 to 14 minutes).
# Starts only when step 2 is installed AND confirmed and the module check (toolbox_1b_backup.sh) was good. The tool itself refuses every module program that is not
# exactly stock D408 or stock C300. Do not switch off and do not take the card out.
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_module" ] || CARD=/media/mp000
i=$CARD
export i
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
rm -f $T
TV=
[ -f $X/tsd/var/carifs.try ] && read TV < $X/tsd/var/carifs.try
if [ $c != 3 ] || [ "$TV" != ok ]; then
	echo "STOPPED: step 2 is not installed and confirmed"
	echo "yet (receiver $c, counter ${TV:-none})."
	echo "Do step 2 first, both runs."
	echo "The module was not touched."
	exit 0
fi
P=$CARD/btcover_module
OK=
[ -s $P/CHECK_OK.txt ] && [ -s $P/PROGRAM_backup.bin ] && read OK < $P/CHECK_OK.txt
if [ "$OK" != ok ]; then
	echo "STOPPED: the module check is missing."
	echo "Run toolbox_1b_backup.sh first and leave the"
	echo "files it makes on the card."
	echo "The module was not touched."
	exit 0
fi
ksh $CARD/btcover_module_run.sh cover
exit 0
