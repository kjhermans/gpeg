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
  catch MACRO2_1
  char 0x20
  commit L2
MACRO2_1:
  range 0x07 0x0d
L2:
  catch L1
LOOP1:
  catch MACRO3_1
  char 0x20
  commit L3
MACRO3_1:
  range 0x07 0x0d
L3:
  partialcommit LOOP1
L1:
  closecapture 2
  ret

MULTILINECOMMENT:
  opencapture 3
  char 0x2d
  char 0x2d
  char 0x5b
  char 0x5b
  catch L4
LOOP4:
  catch L5
  char 0x5d
  char 0x5d
  failtwice
L5:
  any
  partialcommit LOOP4
L4:
  char 0x5d
  char 0x5d
  closecapture 3
  ret

COMMENT:
  opencapture 4
  char 0x2d
  char 0x2d
  catch L6
LOOP6:
  catch SET7_0
  range 0x00 0x09
  commit L7
SET7_0:
  range 0x0b 0xff
L7:
  partialcommit LOOP6
L6:
  char 0x0a
  closecapture 4
  ret

__prefix:
  catch L8
LOOP8:
  catch L10
  call MULTILINECOMMENT
  commit L9
L10:
  catch L11
  call COMMENT
  commit L9
L11:
  call S
L9:
  partialcommit LOOP8
L8:
  ret

INSTRUCTIONS:
  call __prefix
  opencapture 5
  call INSTRUCTION
  catch L13
LOOP13:
  call INSTRUCTION
  partialcommit LOOP13
L13:
  call END
  closecapture 5
  ret

INSTRUCTION:
  call __prefix
  opencapture 6
  catch L15
  call RULEINSTR
  commit L14
L15:
  call LABELDEF
L14:
  closecapture 6
  ret

RULEINSTR:
  call __prefix
  opencapture 7
  catch L18
  call BACKCOMMITINSTR
  commit L17
L18:
  catch L19
  call CALLINSTR
  commit L17
L19:
  catch L20
  call CATCHINSTR
  commit L17
L20:
  catch L21
  call CLOSECAPTUREINSTR
  commit L17
L21:
  catch L22
  call COMMITINSTR
  commit L17
L22:
  catch L23
  call ENDINSTR
  commit L17
L23:
  catch L24
  call FAILTWICEINSTR
  commit L17
L24:
  catch L25
  call FAILINSTR
  commit L17
L25:
  catch L26
  call LIMITINSTR
  commit L17
L26:
  catch L27
  call OPENCAPTUREINSTR
  commit L17
L27:
  catch L28
  call PARTIALCOMMITINSTR
  commit L17
L28:
  catch L29
  call RETINSTR
  commit L17
L29:
  catch L30
  call RANGEINSTR
  commit L17
L30:
  catch L31
  call BITMASKINSTR
  commit L17
L31:
  catch L32
  call CHARINSTR
  commit L17
L32:
  catch L33
  call ANYINSTR
  commit L17
L33:
  catch L34
  call VARINSTR
  commit L17
L34:
  catch L35
  call COUNTERINSTR
  commit L17
L35:
  catch L36
  call CONDJUMPINSTR
  commit L17
L36:
  call ANNOTATION
L17:
  closecapture 7
  ret

END:
  call __prefix
  opencapture 8
  catch L38
  any
  failtwice
L38:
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
  catch L39
  call BOOLEAN
  call UNSIGNED
  commit __NEXT__
L39:
  call HEXBYTE
  call S
  catch L40
  call HEXBYTE
  call S
  partialcommit __NEXT__
  call HEXBYTE
  call S
  commit __NEXT__
L40:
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
  catch L42
  call AN_RULE
  commit L41
L42:
  call AN_BRKP
L41:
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
CTR2:
  catch SET44_0
  range 0x30 0x39
  commit L44
SET44_0:
  catch SET44_1
  range 0x41 0x46
  commit L44
SET44_1:
  range 0x61 0x66
L44:
  condjump 2 CTR2
  closecapture 32
  ret

BOOLEAN:
  call __prefix
  opencapture 33
  catch L46
  char 0x74
  char 0x72
  char 0x75
  char 0x65
  commit L45
L46:
  char 0x66
  char 0x61
  char 0x6c
  char 0x73
  char 0x65
L45:
  closecapture 33
  ret

LABEL:
  call __prefix
  opencapture 34
  catch SET49_0
  range 0x30 0x39
  commit L49
SET49_0:
  catch SET49_1
  range 0x41 0x5a
  commit L49
SET49_1:
  catch SET49_2
  range 0x5f 0x5f
  commit L49
SET49_2:
  range 0x61 0x7a
L49:
  catch L48
  counter 4 63
CTR4:
  catch SET50_0
  range 0x30 0x39
  commit L50
SET50_0:
  catch SET50_1
  range 0x41 0x5a
  commit L50
SET50_1:
  catch SET50_2
  range 0x5f 0x5f
  commit L50
SET50_2:
  range 0x61 0x7a
L50:
  partialcommit __NEXT__
  condjump 4 CTR4
  commit __NEXT__
L48:
  closecapture 34
  ret

IDENT:
  call __prefix
  opencapture 35
  catch SET52_0
  range 0x30 0x39
  commit L52
SET52_0:
  catch SET52_1
  range 0x41 0x5a
  commit L52
SET52_1:
  catch SET52_2
  range 0x5f 0x5f
  commit L52
SET52_2:
  range 0x61 0x7a
L52:
  catch L51
  counter 6 63
CTR6:
  catch SET53_0
  range 0x30 0x39
  commit L53
SET53_0:
  catch SET53_1
  range 0x41 0x5a
  commit L53
SET53_1:
  catch SET53_2
  range 0x5f 0x5f
  commit L53
SET53_2:
  range 0x61 0x7a
L53:
  partialcommit __NEXT__
  condjump 6 CTR6
  commit __NEXT__
L51:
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
L55:
  catch L54
LOOP54:
  range 0x30 0x39
L56:
  partialcommit LOOP54
L54:
  closecapture 40
  ret

BIT:
  call __prefix
  opencapture 41
  range 0x30 0x31
L57:
  closecapture 41
  ret

COLON:
  call __prefix
  opencapture 42
  char 0x3a
  closecapture 42
  ret

