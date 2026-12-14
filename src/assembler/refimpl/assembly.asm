-- GPEG compiler, release 0.7.1

call __main
end 0

__main:
  call TOP
  ret

TOP:
  opencapture 1
  call INSTRUCTIONS
  closecapture 1
  ret

S:
  opencapture 2
  catch __MACRO2_1
  char 0x20
  commit __L2
__MACRO2_1:
  range 0x07 0x0d
__L2:
  catch __BREAK1
__LOOP1:
  catch __MACRO3_1
  char 0x20
  commit __L3
__MACRO3_1:
  range 0x07 0x0d
__L3:
  partialcommit __LOOP1
__BREAK1:
  closecapture 2
  ret

MULTILINECOMMENT:
  opencapture 3
  char 0x2d
  char 0x2d
  char 0x5b
  char 0x5b
  catch __BREAK4
__LOOP4:
  catch __L5
  char 0x5d
  char 0x5d
  failtwice
__L5:
  any
  partialcommit __LOOP4
__BREAK4:
  char 0x5d
  char 0x5d
  closecapture 3
  ret

COMMENT:
  opencapture 4
  char 0x2d
  char 0x2d
  catch __BREAK6
__LOOP6:
  catch __SET7_0
  range 0x00 0x09
  commit __L7
__SET7_0:
  range 0x0b 0xff
__L7:
  partialcommit __LOOP6
__BREAK6:
  char 0x0a
  closecapture 4
  ret

__prefix:
  catch __BREAK8
__LOOP8:
  catch __L10
  call MULTILINECOMMENT
  commit __L9
__L10:
  catch __L11
  call COMMENT
  commit __L9
__L11:
  call S
__L9:
  partialcommit __LOOP8
__BREAK8:
  ret

INSTRUCTIONS:
  call __prefix
  opencapture 5
  call INSTRUCTION
  catch __BREAK13
__LOOP13:
  call INSTRUCTION
  partialcommit __LOOP13
__BREAK13:
  call END
  closecapture 5
  ret

INSTRUCTION:
  call __prefix
  opencapture 6
  catch __L15
  call RULEINSTR
  commit __L14
__L15:
  call LABELDEF
__L14:
  closecapture 6
  ret

RULEINSTR:
  call __prefix
  opencapture 7
  catch __L18
  call BACKCOMMITINSTR
  commit __L17
__L18:
  catch __L19
  call CALLINSTR
  commit __L17
__L19:
  catch __L20
  call CATCHINSTR
  commit __L17
__L20:
  catch __L21
  call CLOSECAPTUREINSTR
  commit __L17
__L21:
  catch __L22
  call COMMITINSTR
  commit __L17
__L22:
  catch __L23
  call ENDINSTR
  commit __L17
__L23:
  catch __L24
  call FAILTWICEINSTR
  commit __L17
__L24:
  catch __L25
  call FAILINSTR
  commit __L17
__L25:
  catch __L26
  call LIMITINSTR
  commit __L17
__L26:
  catch __L27
  call OPENCAPTUREINSTR
  commit __L17
__L27:
  catch __L28
  call PARTIALCOMMITINSTR
  commit __L17
__L28:
  catch __L29
  call RETINSTR
  commit __L17
__L29:
  catch __L30
  call RANGEINSTR
  commit __L17
__L30:
  catch __L31
  call BITMASKINSTR
  commit __L17
__L31:
  catch __L32
  call CHARINSTR
  commit __L17
__L32:
  catch __L33
  call ANYINSTR
  commit __L17
__L33:
  catch __L34
  call VARINSTR
  commit __L17
__L34:
  catch __L35
  call COUNTERINSTR
  commit __L17
__L35:
  catch __L36
  call CONDJUMPINSTR
  commit __L17
__L36:
  call ANNOTATION
__L17:
  closecapture 7
  ret

END:
  call __prefix
  opencapture 8
  catch __L38
  any
  failtwice
__L38:
  closecapture 8
  ret

BACKCOMMITINSTR:
  call __prefix
  opencapture 9
  char 0x62
  char 0x61
  char 0x63
  char 0x6b
  char 0x63
  char 0x6f
  char 0x6d
  char 0x6d
  char 0x69
  char 0x74
  call S
  call LABEL
  closecapture 9
  ret

CALLINSTR:
  call __prefix
  opencapture 10
  char 0x63
  char 0x61
  char 0x6c
  char 0x6c
  call S
  call LABEL
  closecapture 10
  ret

CATCHINSTR:
  call __prefix
  opencapture 11
  char 0x63
  char 0x61
  char 0x74
  char 0x63
  char 0x68
  call S
  call LABEL
  closecapture 11
  ret

CLOSECAPTUREINSTR:
  call __prefix
  opencapture 12
  char 0x63
  char 0x6c
  char 0x6f
  char 0x73
  char 0x65
  char 0x63
  char 0x61
  char 0x70
  char 0x74
  char 0x75
  char 0x72
  char 0x65
  call S
  call SLOT
  closecapture 12
  ret

COMMITINSTR:
  call __prefix
  opencapture 13
  char 0x63
  char 0x6f
  char 0x6d
  char 0x6d
  char 0x69
  char 0x74
  call S
  call LABEL
  closecapture 13
  ret

ENDINSTR:
  call __prefix
  opencapture 14
  char 0x65
  char 0x6e
  char 0x64
  call S
  call CODE
  closecapture 14
  ret

FAILINSTR:
  call __prefix
  opencapture 15
  char 0x66
  char 0x61
  char 0x69
  char 0x6c
  closecapture 15
  ret

FAILTWICEINSTR:
  call __prefix
  opencapture 16
  char 0x66
  char 0x61
  char 0x69
  char 0x6c
  char 0x74
  char 0x77
  char 0x69
  char 0x63
  char 0x65
  closecapture 16
  ret

LIMITINSTR:
  call __prefix
  opencapture 17
  char 0x6c
  char 0x69
  char 0x6d
  char 0x69
  char 0x74
  call S
  call BIT
  call S
  call UNSIGNED
  call S
  call SLOT
  closecapture 17
  ret

OPENCAPTUREINSTR:
  call __prefix
  opencapture 18
  char 0x6f
  char 0x70
  char 0x65
  char 0x6e
  char 0x63
  char 0x61
  char 0x70
  char 0x74
  char 0x75
  char 0x72
  char 0x65
  call S
  call SLOT
  closecapture 18
  ret

PARTIALCOMMITINSTR:
  call __prefix
  opencapture 19
  char 0x70
  char 0x61
  char 0x72
  char 0x74
  char 0x69
  char 0x61
  char 0x6c
  char 0x63
  char 0x6f
  char 0x6d
  char 0x6d
  char 0x69
  char 0x74
  call S
  call LABEL
  closecapture 19
  ret

RETINSTR:
  call __prefix
  opencapture 20
  char 0x72
  char 0x65
  char 0x74
  closecapture 20
  ret

CHARINSTR:
  call __prefix
  opencapture 21
  char 0x63
  char 0x68
  char 0x61
  char 0x72
  call S
  char 0x30
  char 0x78
  call HEXBYTE
  closecapture 21
  ret

RANGEINSTR:
  call __prefix
  opencapture 22
  char 0x72
  char 0x61
  char 0x6e
  char 0x67
  char 0x65
  call S
  char 0x30
  char 0x78
  call HEXBYTE
  call S
  char 0x30
  char 0x78
  call HEXBYTE
  closecapture 22
  ret

BITMASKINSTR:
  call __prefix
  opencapture 23
  char 0x62
  char 0x69
  char 0x74
  char 0x6d
  char 0x61
  char 0x73
  char 0x6b
  call S
  catch __L39
  call BOOLEAN
  call UNSIGNED
  commit __NEXT__
__L39:
  call HEXBYTE
  call S
  catch __L40
  call HEXBYTE
  call S
  partialcommit __NEXT__
  call HEXBYTE
  call S
  commit __NEXT__
__L40:
  closecapture 23
  ret

ANYINSTR:
  call __prefix
  opencapture 24
  char 0x61
  char 0x6e
  char 0x79
  closecapture 24
  ret

VARINSTR:
  call __prefix
  opencapture 25
  char 0x76
  char 0x61
  char 0x72
  call S
  call SLOT
  closecapture 25
  ret

COUNTERINSTR:
  call __prefix
  opencapture 26
  char 0x63
  char 0x6f
  char 0x75
  char 0x6e
  char 0x74
  char 0x65
  char 0x72
  call S
  call REGISTER
  call S
  call UNSIGNED
  closecapture 26
  ret

CONDJUMPINSTR:
  call __prefix
  opencapture 27
  char 0x63
  char 0x6f
  char 0x6e
  char 0x64
  char 0x6a
  char 0x75
  char 0x6d
  char 0x70
  call S
  call REGISTER
  call S
  call LABEL
  closecapture 27
  ret

ANNOTATION:
  call __prefix
  opencapture 28
  char 0x40
  char 0x40
  catch __L42
  call AN_RULE
  commit __L41
__L42:
  call AN_BRKP
__L41:
  char 0x0a
  closecapture 28
  ret

AN_RULE:
  call __prefix
  opencapture 29
  char 0x72
  char 0x75
  char 0x6c
  char 0x65
  char 0x3a
  char 0x20
  char 0x6c
  char 0x69
  char 0x6e
  char 0x65
  char 0x6e
  char 0x6f
  char 0x3d
  call UNSIGNED
  char 0x2c
  char 0x20
  char 0x6e
  char 0x61
  char 0x6d
  char 0x65
  char 0x3d
  call IDENT
  closecapture 29
  ret

AN_BRKP:
  call __prefix
  opencapture 30
  char 0x62
  char 0x72
  char 0x65
  char 0x61
  char 0x6b
  char 0x70
  char 0x6f
  char 0x69
  char 0x6e
  char 0x74
  closecapture 30
  ret

LABELDEF:
  call __prefix
  opencapture 31
  call LABEL
  call COLON
  closecapture 31
  ret

HEXBYTE:
  call __prefix
  opencapture 32
  counter 2 2
__CTR2:
  catch __SET44_0
  range 0x30 0x39
  commit __L44
__SET44_0:
  catch __SET44_1
  range 0x41 0x46
  commit __L44
__SET44_1:
  range 0x61 0x66
__L44:
  condjump 2 __CTR2
  closecapture 32
  ret

BOOLEAN:
  call __prefix
  opencapture 33
  catch __L46
  char 0x74
  char 0x72
  char 0x75
  char 0x65
  commit __L45
__L46:
  char 0x66
  char 0x61
  char 0x6c
  char 0x73
  char 0x65
__L45:
  closecapture 33
  ret

LABEL:
  call __prefix
  opencapture 34
  catch __SET49_0
  range 0x30 0x39
  commit __L49
__SET49_0:
  catch __SET49_1
  range 0x41 0x5a
  commit __L49
__SET49_1:
  catch __SET49_2
  range 0x5f 0x5f
  commit __L49
__SET49_2:
  range 0x61 0x7a
__L49:
  catch __L48
  counter 4 63
__CTR4:
  catch __SET50_0
  range 0x30 0x39
  commit __L50
__SET50_0:
  catch __SET50_1
  range 0x41 0x5a
  commit __L50
__SET50_1:
  catch __SET50_2
  range 0x5f 0x5f
  commit __L50
__SET50_2:
  range 0x61 0x7a
__L50:
  partialcommit __NEXT__
  condjump 4 __CTR4
  commit __NEXT__
__L48:
  closecapture 34
  ret

IDENT:
  call __prefix
  opencapture 35
  catch __SET52_0
  range 0x30 0x39
  commit __L52
__SET52_0:
  catch __SET52_1
  range 0x41 0x5a
  commit __L52
__SET52_1:
  catch __SET52_2
  range 0x5f 0x5f
  commit __L52
__SET52_2:
  range 0x61 0x7a
__L52:
  catch __L51
  counter 6 63
__CTR6:
  catch __SET53_0
  range 0x30 0x39
  commit __L53
__SET53_0:
  catch __SET53_1
  range 0x41 0x5a
  commit __L53
__SET53_1:
  catch __SET53_2
  range 0x5f 0x5f
  commit __L53
__SET53_2:
  range 0x61 0x7a
__L53:
  partialcommit __NEXT__
  condjump 6 __CTR6
  commit __NEXT__
__L51:
  closecapture 35
  ret

CODE:
  call __prefix
  opencapture 36
  call UNSIGNED
  closecapture 36
  ret

SLOT:
  call __prefix
  opencapture 37
  call UNSIGNED
  closecapture 37
  ret

REGISTER:
  call __prefix
  opencapture 38
  call UNSIGNED
  closecapture 38
  ret

TYPE:
  call __prefix
  opencapture 39
  call UNSIGNED
  closecapture 39
  ret

UNSIGNED:
  call __prefix
  opencapture 40
  range 0x30 0x39
__L55:
  catch __BREAK54
__LOOP54:
  range 0x30 0x39
__L56:
  partialcommit __LOOP54
__BREAK54:
  closecapture 40
  ret

BIT:
  call __prefix
  opencapture 41
  range 0x30 0x31
__L57:
  closecapture 41
  ret

COLON:
  call __prefix
  opencapture 42
  char 0x3a
  closecapture 42
  ret

