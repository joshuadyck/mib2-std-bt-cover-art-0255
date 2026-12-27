#!/bin/ksh
# Only if toolbox_4_check.sh found that no picture comes: puts the receiver WITH LOG in place of the receiver of step 2.
# Same program, it also writes what the Bluetooth module reports to /tmp/btcover.txt (memory, numbers only).
# The module is not touched. Undo: toolbox_undo_files.sh, as before (factory file is kept beside it and on the card).
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_files" ] || CARD=/media/mp000
X=$BTCOVER_TEST_ROOT
D=$CARD/btcover_files
A=$X/tsd/bin/wirelessadapter/tsd.mibstd2.system.wirelessadapter.main
RW=$X/tsd/etc/persistence/esd/scripts/util_mount.sh
RO=$X/tsd/etc/persistence/esd/scripts/util_mount_ro.sh
T=$X/tmp/hmipatch.log
N=$D/patches/adapter_eu0255nav.btp
G=$D/patches/adapter_eu0255nav_log.btp
R=$D/log_install.txt
say() { echo "$*"; echo "$*" >> $R; }
stop() { say "STOPPED: $1"; say "Nothing changed."; rm -f $T; sync; exit 0; }
chk() { $T check $1 $2 > /dev/null 2>&1; c=$?; }
echo "log receiver" > $R
[ -s $R ] || { echo "ERROR: cannot write to the card."; exit 0; }
if [ -n "$BTCOVER_TEST_TOOL" ]; then cp $BTCOVER_TEST_TOOL $T; else cp $D/hmipatch $T; fi
chmod 755 $T
$T same $T $T > /dev/null 2>&1 || stop "the tool does not run."
[ -f $RW ] && [ -f $RO ] || stop "mount helpers not found."
chk $A $G
if [ $c = 3 ]; then say "Already in place. Restart, play music,"; say "then run toolbox_4_check.sh."; rm -f $T; sync; exit 0; fi
chk $A $N; [ $c = 3 ] || stop "the receiver of step 2 is not there ($c)."
TV=
[ -f $X/tsd/var/carifs.try ] && read TV < $X/tsd/var/carifs.try
[ "$TV" = ok ] || stop "step 2 is not confirmed."
O=$A.before_btcover
chk $O $G; [ $c = 0 ] || O=$D/undo/adapter.old
chk $O $G; [ $c = 0 ] || stop "the kept factory file was not found ($c)."
cp $A $D/undo/adapter.step2; sync
$T same $A $D/undo/adapter.step2 > /dev/null 2>&1 || stop "could not save to the card."
. $RW
rm -f $A.new
cp -p $A $A.new && $T apply $O $G $A.new >> $R 2>&1
chk $A.new $G
if [ $c != 3 ] || [ ! -x $A.new ]; then
	rm -f $A.new; sync; . $RO
	stop "the new file could not be made ($c)."
fi
mv -f $A.new $A; sync
chk $A $G
if [ $c != 3 ] || [ ! -x $A ]; then
	say "ERROR after the swap ($c)."
	cp -p $O $A.new && cat $D/undo/adapter.step2 > $A.new && mv -f $A.new $A; sync
	chk $A $N; say "Receiver of step 2 back: $c (3 = yes)"
	. $RO; rm -f $T; sync; exit 0
fi
. $RO
say "DONE: receiver with log is in place."
say "Now restart (hold the power knob 10 s),"
say "play music, run toolbox_4_check.sh."
rm -f $T; sync
exit 0
