		INCLUDE	"lowlevel/rc800.i"

		INCLUDE	"string.i"

; ---------------------------------------------------------------------------
; -- Compare two strings
; --
; -- Inputs:
; --   ft - pointer to string
; --   bc - pointer to string
; --
; -- Output:
; --    f - result of lexical comparison, use unsigned condition codes
; --
		SECTION	"StringCompare",CODE
StringCompare:
		push	bc/de/hl

		ld	de,ft

		ld	t,(bc+)
		ld	f,t
		ld	t,(de+)
		cmp	t,f
		push	ft
		ld/ltu	t,f
		ld	l,t

.loop		ld	t,(bc+)
		ld	f,t
		ld	t,(de+)
		cmp	t,f
		j/ne	.exit
		dj	l,.loop

		popa
		j	(hl)

.exit		swap	ft
		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Case-insensitive compare two strings
; --
; -- Inputs:
; --   ft - pointer to string
; --   bc - pointer to string
; --
; -- Output:
; --    f - result of lexical comparison, use unsigned condition codes
; --
		SECTION	"StringCompareCase",CODE
StringCompareCase:
		push	bc/de/hl

		ld	de,ft

		ld	t,(bc+)
		ld	f,t
		ld	t,(de+)
		cmp	t,f
		push	ft
		ld/ltu	t,f
		ld	l,t

.loop		ld	t,(bc+)
		push	hl
		jal	CharToLower
		pop	hl
		ld	h,t
		ld	t,(de+)
		push	hl
		jal	CharToLower
		pop	hl
		cmp	t,h
		j/ne	.exit
		dj	l,.loop

		popa
		j	(hl)

.exit		swap	ft
		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Convert an ASCII (A-Z) character to lower case
; --
; -- Inputs:
; --    t - character
; --
; -- Outputs:
; --    t - character
; --
CharToLower:
		cmp	t,'A'
		j/ltu	.done
		cmp	t,'Z'
		j/gtu	.done
		add	t,'a'-'A'
.done		j	(hl)


; ---------------------------------------------------------------------------
; -- Clear a string (set it to the empty string)
; --
; -- Inputs:
; --   bc - pointer to string
; --
		SECTION	"StringClear",CODE
StringClear:
		push	ft

		ld	t,0
		ld	(bc),t

		pop	ft
		j	(hl)


; ---------------------------------------------------------------------------
; -- Drop characters off left side
; --
; -- Inputs:
; --    t - number of characters to drop
; --   bc - pointer to string
; --
		SECTION	"StringDropLeft",CODE
StringDropLeft:
		pusha

		ld	l,t

		ld	t,(bc)
		cmp	t,l
		j/leu	.consume
		sub	t,l
		ld	l,t	; l = new length
		j	.copy

.consume
		; consume string completely

		ld	t,0
		ld	(bc+),t

		popa
		j	(hl)

.copy		pop	ft
		push	ft

		ld	f,0
		add	ft,bc
		ld	de,ft
		add	de,1	; source

		ld	t,l
		ld	(bc+),t
		ld	f,t

.loop		ld	t,(de+)
		ld	(bc+),t
		dj	f,.loop

		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Trim white space off string end
; --
; -- Inputs:
; --   bc - pointer to string
; --
		SECTION	"StringTrimRight",CODE
StringTrimRight:
		push	ft
		push	bc

		ld	t,(bc)
		ld	f,0
		add	ft,bc
		ld	bc,ft

.find		ld	t,(bc+)	; stepped load; the walk-back below accounts for the step
		sub	bc,2
		cmp	t,' '
		j/leu	.find

		ld	ft,bc
		pop	bc
		sub	ft,bc
		add	t,1
		ld	(bc),t

		pop	ft
		j	(hl)


; ---------------------------------------------------------------------------
; -- Append character to end of string
; --
; -- Inputs:
; --    t - character to append
; --   bc - pointer to string
; --
; -- Outputs:
; --    t - new string length
; --
		SECTION	"StringAppendChar",CODE
StringAppendChar:
		push	bc/de

		ld	d,t
		ld	t,(bc)
		add	t,1
		ld	(bc),t
		ld	f,0
		add	ft,bc
		ld	(ft),d

		pop	bc/de
		j	(hl)


; ---------------------------------------------------------------------------
; -- Append characters to end of string
; --
; -- Inputs:
; --   ft - pointer to string
; --   bc - pointer to chars (BSS)
; --    d - number of chars
; --
		SECTION	"StringAppendChars",CODE
StringAppendChars:
		pusha

		; set new length
		ld	hl,ft
		ld	t,(hl)
		push	ft
		add	t,d
		ld	(hl+),t

		; adjust dest pointer
		pop	ft
		ld	f,0
		add	ft,hl
		ld	hl,ft

		add	d,1
		j	.start

.loop		ld	t,(bc+)
		ld	(hl+),t
.start		dj	d,.loop

		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Append string in BSS segment to end of string
; --
; -- Inputs:
; --   ft - pointer to destination string
; --   bc - pointer to Pascal string (BSS)
; --
		SECTION	"StringAppendString",CODE
StringAppendString:
		pusha

		exg	ft,bc
		ld	d,(ft)
		add	ft,1
		exg	ft,bc

		jal	StringAppendChars

		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Append string in code segment to end of string
; --
; -- Inputs:
; --   bc - pointer to string
; --   de - pointer to string to append
; --
		SECTION	"StringAppendDataString",CODE
StringAppendDataString:
		pusha

		lco	t,(de)
		add	de,1

		; update destination length

		ld	h,t
		ld	t,(bc+)	; stepped load; store below rewinds BC, landing one above
		push	ft
		add	t,h
		sub	bc,1
		ld	(bc+),t
		pop	ft

		; adjust destination pointer

		ld	f,0
		add	ft,bc
		ld	bc,ft

		cmp	h,0
		j/eq	.exit

.loop		lco	t,(de)
		ld	(bc+),t
		add	de,1
		dj	h,.loop

.exit		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Copy string
; --
; -- Inputs:
; --   bc - destination
; --   de - source
; --
		SECTION	"StringCopy",CODE
StringCopy:
		pusha

		ld	t,(de+)
		ld	(bc+),t

		cmp	t,0
		j/eq	.exit

		ld	f,t
.loop		ld	t,(de+)
		ld	(bc+),t
		dj	f,.loop

.exit		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Copy string
; --
; -- Inputs:
; --   bc - destination
; --   de - source
; --
		SECTION	"StringCopyData",CODE
StringCopyData:
		pusha

		lco	t,(de+)
		ld	(bc+),t

		cmp	t,0
		j/eq	.exit

		ld	f,t
.loop		lco	t,(de+)
		ld	(bc+),t
		dj	f,.loop

.exit		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Split string at separator. Destination must be at least source string
; -- length + 2. Destination will be filled with a array of strings, the
; -- last one having a length of 0. Initial, trailing and consecutive
; -- separators will be ignored, no empty strings are stored.
; --
; -- Inputs:
; --    t - separator
; --   bc - destination (BSS)
; --   de - source (BSS)
; --
		SECTION	"StringSplit",CODE
StringSplit:
		pusha

		ld	l,t	; l = separator
		ld	t,(de+)
		ld	h,t	; h = string length remaining

.next_string	push	bc
		add	bc,1	; skip length byte

.next_char	cmp	h,0
		j/eq	.string_end

		ld	t,(de+)
		sub	h,1
		cmp	t,l
		j/eq	.string_end

		ld	(bc+),t
		j	.next_char

.string_end	ld	ft,bc
		swap	bc	; restore start of string
		sub	ft,bc
		sub	ft,1	; adjust for length byte
		ld	(bc),t
		cmp	t,0
		swap/eq	bc	; don't store empty string
		pop	bc

		cmp	h,0
		j/ne	.next_string

		ld	t,0
		ld	(bc+),t	; length byte

		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Find character in memory
; --
; -- Inputs:
; --   ft - memory
; --    b - character
; --    c - maximum length
; --
; -- Outputs:
; --    f - "eq" if found
; --  ft' - pointer to character or non existant if f "ne"
; --
		SECTION	"MemoryCharN",CODE
MemoryCharN:
		push	bc/de/hl

		ld	de,ft
.loop		ld	t,(de+)	; stepped load replaces the old add de,1
		cmp	t,b
		j/eq	.found
		dj	c,.loop

		ld	f,FLAGS_NE
		j	.exit
		
.found		sub	de,1	; undo the step: FT must point at the found byte
		ld	ft,de
		push	ft
		ld	f,FLAGS_EQ

.exit		pop	bc/de/hl
		j	(hl)


; ---------------------------------------------------------------------------
; -- Find character in string, search from the end
; --
; -- Inputs:
; --   ft - memory
; --    b - character
; --
; -- Outputs:
; --    f - "eq" if found
; --  ft' - pointer to character or non existant if f "ne"
; --
		SECTION	"StringReverseChar",CODE
StringReverseChar:
		push	bc/de/hl

		ld	c,(ft)
		add	ft,1
		jal	MemoryReverseCharN

		pop	bc/de/hl
		j	(hl)


; ---------------------------------------------------------------------------
; -- Find character in memory, searching from the end
; --
; -- Inputs:
; --   ft - memory
; --    b - character
; --    c - maximum length
; --
; -- Outputs:
; --    f - "eq" if found
; --  ft' - pointer to character or non existant if f "ne"
; --
		SECTION	"MemoryCharN",CODE
MemoryReverseCharN:
		push	bc/de/hl

		ld	de,ft

		cmp	c,0
		j/eq	.empty

		ld	f,0
		ld	t,c
		add	ft,de
		ld	de,ft
		sub	de,1

.loop		ld	t,(de)
		cmp	t,b
		j/eq	.found
		sub	de,1
		dj	c,.loop

.empty		ld	f,FLAGS_NE
		j	.exit
		
.found		ld	ft,de
		push	ft
		ld	f,FLAGS_EQ

.exit		pop	bc/de/hl
		j	(hl)


; ---------------------------------------------------------------------------
; -- Compare memory content
; --
; -- Inputs:
; --   ft - memory
; --   bc - memory
; --    d - bytes to compare
; --
; -- Outputs:
; --    f - flags set according to result of comparing memory pointed to by
; --        ft and bc
; --
		SECTION	"MemoryCompareN",CODE
MemoryCompareN:
		push	bc/de/hl

		ld	hl,ft

.loop		ld	t,(bc+)
		ld	f,t
		ld	t,(hl+)

		cmp	t,f
		j/ne	.done

		dj	d,.loop

		ld	f,FLAGS_EQ

.done		pop	bc/de/hl
		j	(hl)


; ---------------------------------------------------------------------------
; -- Convert digit (any base) to ASCII
; --
; -- Inputs:
; --    t - digit
; --
; -- Outputs:
; --    t - character
; --
		SECTION	"DigitToAscii",CODE
DigitToAscii:
		cmp	t,10
		j/ltu	.decimal
		add	t,'A'-10
		j	(hl)
.decimal	add	t,'0'
		j	(hl)
