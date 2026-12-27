#!/bin/ksh
# No cover on the screen? Shows how far the picture gets. READ ONLY: changes nothing on the unit or the module.
# Play music over Bluetooth, start this, then skip to the next song on the PHONE every 5 seconds or so until it ends.
# Record: btcover_files/coverN.txt (numbers and status lines only: no titles, names or addresses).
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_files" ] || CARD=/media/mp000
X=$BTCOVER_TEST_ROOT
D=$CARD/btcover_files
A=$X/tsd/bin/wirelessadapter/tsd.mibstd2.system.wirelessadapter.main
PIC=$X/tmp/btcover.jpg
LOG=$X/tmp/btcover.txt
T=$X/tmp/hmipatch.check
SECS=${BTCOVER_TEST_SECS:-90}
n=1
while [ -f $D/cover$n.txt ]; do n=$((n+1)); done
R=$D/cover$n.txt
say() {   # to the record, and to the screen folded to 46 columns
	echo "$*" >> $R
	_l=""
	set -f
	for _w in $*; do
		if [ -z "$_l" ]; then _l=$_w
		elif [ $((${#_l} + ${#_w})) -lt 46 ]; then _l="$_l $_w"
		else echo "$_l"; _l="  $_w"; fi
	done
	set +f
	echo "$_l"
}
echo "cover check, run $n" > $R
if [ ! -s $R ]; then echo "ERROR: cannot write to the card."; exit 0; fi
if [ -n "$BTCOVER_TEST_TOOL" ]; then cp $BTCOVER_TEST_TOOL $T; else cp $D/hmipatch $T; fi
chmod 755 $T
REC="NOT known"
$T check $A $D/patches/adapter_eu0255nav.btp > /dev/null 2>&1; c=$?
[ $c = 0 ] && REC="NOT installed"
[ $c = 3 ] && REC="installed"
if [ $c != 0 ] && [ $c != 3 ]; then
	$T check $A $D/patches/adapter_eu0255nav_log.btp > /dev/null 2>&1; [ $? = 3 ] && REC="installed, with log"
fi
$T probe $X/tsd/hmi/tsd.mibstd2.hmi.car.ifs > /dev/null 2>&1; c=$?
SCR="NOT patched (code $c)"; [ $c = 3 ] && SCR=patched
rm -f $T
TV=none
[ -f $X/tsd/var/carifs.try ] && read TV < $X/tsd/var/carifs.try
say "Receiver: $REC. Screen: $SCR, counter $TV."
say "Now skip songs on the phone, about every 5 s, for $SECS s."
pic() {   # size and time of the picture file, empty = no file
	P=""; S=""
	if [ -f $PIC ]; then
		P=`ls -l $PIC 2>/dev/null`
		set -- $P; S=$5
	fi
}
k=0; w=0; L=start
while [ $w -lt $SECS ]; do
	pic
	if [ "$P" != "$L" ]; then
		if [ -n "$P" ]; then k=$((k+1)); say "$w s: picture file, $S bytes"
		else say "$w s: no picture file"; fi
		L=$P
	fi
	sleep 3; w=$((w+3))
done
# what the receiver wrote to the unit's own log: only its own fixed lines are taken over
echo "-- receiver lines in the unit's log" >> $R
z=0
sloginfo 2>/dev/null | grep "cover: " > $X/tmp/btcover.slog 2>/dev/null
while read l; do
	m=${l##*cover: }
	case "$m" in
	"receiver ready ("*|"no picture for this song"*|"end, status "*|*" bytes in "*" pieces, file written ("*|"file not written"*) z=$((z+1)); echo "$m" >> $R ;;
	esac
done < $X/tmp/btcover.slog
rm -f $X/tmp/btcover.slog
echo "-- $z lines" >> $R
if [ -f $LOG ]; then
	echo "-- module reports" >> $R
	st=0
	while read a b c d e f; do
		echo "$a $b $c $d $e $f" >> $R
		[ "$b" = stage ] && st=$((st+1))
	done < $LOG
	say "Module reports: $st. Last ones:"
	tail -6 $LOG
fi
sync
if [ $k -gt 0 ]; then say "RESULT: pictures reach the unit ($k seen). If the screen shows none, the fault is on the screen side."
elif [ "$REC" = "installed, with log" ]; then say "RESULT: no picture came. The reports are in the record."
elif [ "$REC" = installed ]; then say "RESULT: no picture came. Next: toolbox_5_log.sh"
else say "RESULT: the receiver is $REC. No picture can come."; fi
say "Record: btcover_files/cover$n.txt"
sync
exit 0
