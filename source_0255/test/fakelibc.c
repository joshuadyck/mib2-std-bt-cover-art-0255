/* stand-in library for the emulator: only so that the receiver's search for unlink() has a real symbol table to read */
int open(void){return 0;} int filler1(void){return 1;} int unlink(void){return 0;} int filler2(void){return 2;}
