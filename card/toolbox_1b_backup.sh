#!/bin/ksh
# Before step 3: reads the Bluetooth module, writes nothing to the unit or the module. Restart the unit afterwards.
#   part 1  the module's program (needed): PROGRAM_backup.bin. Same read as step 3 does before it writes.
#   part 2  the whole 8 MB chip (extra, may not be possible): PRIVATE_full_backup.bin. PRIVATE: holds the module's
#           address, keys and paired phones. Do not share it.
# Records: btcover_module/checkN.txt (numbers and status lines only).
CARD=$i
[ -z "$CARD" ] && CARD=${0%/*}
[ -d "$CARD/btcover_module" ] || CARD=/media/mp000
X=$BTCOVER_TEST_ROOT
P=$CARD/btcover_module
T=$X/tmp/btmodtool
n=1
while [ -f $P/check$n.txt ]; do n=$((n+1)); done
R=$P/check$n.txt
say() {   # folded to 46 columns, the Tools screen cuts long lines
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
echo "module check, run $n" > $R
if [ ! -s $R ]; then say "ERROR: cannot write to the card (lock switch? card full?). Nothing done."; exit 0; fi
if [ ! -s $P/btmodtool ]; then
	echo "ERROR: btmodtool is missing on the card" >> $R; sync
	say "ERROR: btcover_module/btmodtool is missing on the card. Nothing done."; exit 0
fi
# readmod MODE FILE : runs the tool in the background and waits. Sets ex (exit code, empty = no end seen), why, fast, name
readmod() {
	Q=$P/part_$1.txt
	echo "part $1" > $Q
	if [ -n "$BTCOVER_TEST_MODTOOL" ]; then cp $BTCOVER_TEST_MODTOOL $T; else cp $P/btmodtool $T; fi
	chmod 755 $T
	(
		trap "" HUP INT TERM
		export LD_LIBRARY_PATH=/tsd/lib/common:$LD_LIBRARY_PATH
		$T $1 $2 >> $Q 2>&1
		echo "exit code $?" >> $Q
		rm -f $T
		sync
	) > /dev/null 2>&1 < /dev/null &
	ex=""; w=0; lp=-1; slow=""
	while [ -z "$ex" ] && [ $w -lt 3000 ]; do
		sleep 2; w=$((w+2)); p=""; why=""; fast=""; name=""
		while read a b c d; do
			case "$a $b $c $d" in
			"$1: "*" % ") p=$b ;;
			"exit code "*) ex=$c ;;
			*"SYNC answered at 921600"*) fast=1 ;;
			"program checksum "*) name="$d" ;;
			"line "*|"STATE: "*|"btmodtool: "*|"part "*|"name service"*|"PRIVATE "*|"first stage"*|"flash chip"*|"application header"*|"update mode: SYNC"*|"note: "*) ;;
			*) why="$a $b $c $d" ;;
			esac
		done < $Q
		if [ -n "$p" ] && [ "$p" != "$lp" ]; then
			lp=$p; echo "  $p %"
			if [ -z "$fast" ] && [ -z "$slow" ]; then slow=1; say "The link runs at the slow speed. This can take more than half an hour."; fi
		fi
	done
	while read l; do echo "$l"; done < $Q >> $R
	echo "waited $w s" >> $R
	[ -n "$ex" ] && rm -f $Q
	sync
}
echo "Leave the card in and the unit on."
OK=
[ -s $P/CHECK_OK.txt ] && [ -s $P/PROGRAM_backup.bin ] && read OK < $P/CHECK_OK.txt
if [ "$OK" = ok ]; then
	echo "Part 1: already done on this card."
else
	rm -f $P/CHECK_OK.txt
	echo "Part 1 of 2: the module's program"
	readmod dump $P/PROGRAM_backup.bin
	if [ "$ex" != 0 ] || [ ! -s $P/PROGRAM_backup.bin ]; then
		if [ -z "$ex" ]; then say "NOT finished after $w s. It is still reading. Leave the unit on for a while, then check the card."
		else say "FAILED (code $ex) after $w s. Reason:"; say "$why"; fi
		say "Step 3 stays locked. Record: btcover_module/check$n.txt"
		say "Now restart the unit (hold the power knob about 10 s)."
		exit 0
	fi
	say "Part 1 good, $w s. Module program: $name"
	case "$name" in
	stock*) if [ -n "$fast" ]; then echo ok > $P/CHECK_OK.txt
		else echo "slow link" >> $R; say "The module only answered at the slow speed. Step 3 stays locked, a write would take hours."; fi ;;
	*) echo "not a stock program" >> $R; say "This is not a stock program the patches know. Step 3 stays locked." ;;
	esac
	sync
fi
if [ -s $P/FULL_OK.txt ] && [ -s $P/PRIVATE_full_backup.bin ]; then
	echo "Part 2: already done on this card."
elif [ "$OK" != ok ] && [ -z "$fast" ]; then
	echo "Part 2: left out, the link is too slow."
else
	echo "Part 2 of 2: the whole chip (extra)"
	readmod backup $P/PRIVATE_full_backup.bin
	if [ "$ex" = 0 ] && [ -s $P/PRIVATE_full_backup.bin ]; then echo ok > $P/FULL_OK.txt; say "Part 2 good, $w s."
	else
		say "Part 2 not possible (code ${ex:-none}, $w s). It is only an extra. Reason:"; say "${why:-no end seen}"
	fi
fi
sync
OK=
[ -s $P/CHECK_OK.txt ] && read OK < $P/CHECK_OK.txt
if [ "$OK" = ok ]; then echo "RESULT: ready for step 3."; else echo "RESULT: step 3 stays locked."; fi
say "Now restart the unit (hold the power knob about 10 s)."
exit 0
