INCLUDE	"heap.i"

; End of list is indicated by
; IsFree = 0
; Size = 0
; Prev = ???

		RSRESET
; The fields that indicate end-of-list must come first
heap_IsFree	RB	1
heap_Size	RW	1
heap_EOL	RB	0
heap_Prev	RW	1
heap_SIZEOF	RB	0

; ---------------------------------------------------------------------------
; -- Initialize heap
; --
; -- Inputs:
; --   ft - pointer to heap
; --   bc - size of heap in bytes
; --
		SECTION	"HeapInit",CODE
HeapInit:
		pusha

		ld	de,heap
		ld	(de),t
		add	de,1
		exg	f,t
		ld	(de),t
		exg	f,t

		ld	d,1
		ld	(ft+),d		; IsFree		

		sub	bc,heap_EOL

		ld	(ft+),c		; Size (low)
		ld	(ft+),b		; Size (high)

		ld	d,0
		ld	(ft+),d		; Prev
		ld	(ft+),d		; Prev

		add	ft,bc
		sub	ft,heap_SIZEOF

		ld	(ft+),d		; IsFree
		ld	(ft+),d		; Size
		ld	(ft),d		; Size

		popa
		j	(hl)


; ---------------------------------------------------------------------------
; -- Allocate a block of memory from the heap
; --
; -- Inputs:
; --   ft - number of bytes to allocate
; --
; -- Outputs:
; --   ft - block or null if not enough memory available
; --
		SECTION	"HeapAlloc",CODE
HeapAlloc:
		push	bc/de/hl

		ld	hl,ft
		add	hl,heap_SIZEOF

		ld	ft,heap
		ld	c,(ft+)
		ld	b,(ft+)

.loop		ld	t,(bc)
		cmp	t,0
		j/eq	.next

		sub	bc,heap_Size+1
		sub	ft,hl
		ld	de,ft
		tst	ft
		j/ltu	.next

		ld	ft,de
		ld	de,heap_SIZEOF
		cmp	ft,de
		j/leu	.whole_block

		; block is large enough and must be split

		; bc - old block, split this and return first section
		; hl - new size of first section

		ld	ft,hl
		jal	splitBlock

.whole_block	ld	t,0
		ld	(bc),t	; IsFree
		ld	ft,bc
		add	ft,heap_SIZEOF
		j	.exit

.no_free	ld	ft,de
		j	.exit

.next		add	bc,heap_Size
		ld	t,(bc)
		add	bc,1
		exg	f,t
		ld	t,(bc)
		exg	f,t

		ld	de,ft
		tst	de
		j/eq	.no_free
		ld	ft,de

		sub	bc,heap_Size+1
		add	ft,bc
		ld	bc,ft
		j	.loop
.exit
		pop	bc/de/hl
		j	(hl)


; ft - size of first section incl. header
; bc - block to split
splitBlock:
		pusha

		ld	hl,ft		; hl - size of first section

		add	ft,bc
		ld	de,ft		; de - second block

		; set up second block

		ld	t,1
		ld	(de+),t		; IsFree
		ld	ft,bc
		ld	(de),t		; Prev (low)
		add	de,1
		exg	f,t
		ld	(de),t		; Prev (high)
		exg	f,t

		add	bc,heap_Size
		ld	t,(bc)
		add	bc,1
		exg	f,t
		ld	t,(bc)
		exg	f,t
		sub	ft,hl

		add	de,heap_Size-(heap_Prev+1)
		ld	(de),t		; Size (low)
		add	de,1
		exg	f,t
		ld	(de),t		; Size (high)
		exg	f,t

		; set up first block

		ld	t,0
		add	bc,heap_Free-(heap_Size+1)
		ld	(bc+),t		; IsFree
		add	bc,heap_Size-(heap_Free+1)
		ld	ft,hl
		ld	(bc),t		; Size (low)
		add	bc,1
		exg	f,t
		ld	(bc),t		; Size (high)
		exg	f,t

		popa
		j	(hl)



; ---------------------------------------------------------------------------
; -- Return a block of memory to the heap
; --
; -- Inputs:
; --   ft - block to free
; --
; --
		SECTION	"HeapFree",CODE
HeapFree:
		pusha

		ld	hl,ft
		ld	bc,ft

		add	hl,heap_Size
		ld	t,(hl)
		add	hl,1
		exg	f,t
		ld	t,(hl)
		exg	f,t
		add	ft,bc
		ld	de,ft		; de - next
		ld	t,(de)		; IsFree
		cmp	t,0
		j/ne	.next_not_free

		jal	mergeBlocks

.next_not_free

; bc - first block
; de - second block
mergeBlocks:


		popa
		j	(hl)
	

		SECTION	"HeapVars",BSS
heap		DS	2
