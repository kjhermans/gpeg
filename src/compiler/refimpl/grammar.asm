-- GPEG compiler, release 0.7.1

call __main
end 0

__main:
  call GRAMMAR
  ret

GRAMMAR:
  opencapture 1
  catch __L2
  call RULE
  catch __BREAK3
__LOOP3:
  call RULE
  partialcommit __LOOP3
__BREAK3:
  commit __L1
__L2:
  call EXPRESSION
__L1:
  call END
  closecapture 1
  ret

S:
  opencapture 2
  catch __MACRO6_1
  char 0x20
  commit __L6
__MACRO6_1:
  range 0x07 0x0d
__L6:
  catch __BREAK5
__LOOP5:
  catch __MACRO7_1
  char 0x20
  commit __L7
__MACRO7_1:
  range 0x07 0x0d
__L7:
  partialcommit __LOOP5
__BREAK5:
  closecapture 2
  ret

MULTILINECOMMENT:
  opencapture 3
  char 0x2d
  char 0x2d
  char 0x5b
  char 0x5b
  catch __BREAK8
__LOOP8:
  catch __L9
  char 0x5d
  char 0x5d
  failtwice
__L9:
  any
  partialcommit __LOOP8
__BREAK8:
  char 0x5d
  char 0x5d
  closecapture 3
  ret

COMMENT:
  opencapture 4
  char 0x2d
  char 0x2d
  catch __BREAK10
__LOOP10:
  catch __SET11_0
  range 0x00 0x09
  commit __L11
__SET11_0:
  range 0x0b 0xff
__L11:
  partialcommit __LOOP10
__BREAK10:
  char 0x0a
  closecapture 4
  ret

__prefix:
  catch __BREAK12
__LOOP12:
  catch __L14
  call MULTILINECOMMENT
  commit __L13
__L14:
  catch __L15
  call COMMENT
  commit __L13
__L15:
  call S
__L13:
  partialcommit __LOOP12
__BREAK12:
  ret

END:
  call __prefix
  opencapture 5
  catch __L17
  any
  failtwice
__L17:
  closecapture 5
  ret

RULE:
  call __prefix
  opencapture 6
  call IDENT
  call LEFTARROW
  call EXPRESSION
  closecapture 6
  ret

EXPRESSION:
  call __prefix
  opencapture 7
  call TERMS
  catch __BREAK18
__LOOP18:
  opencapture 8
  call OR
  call TERMS
  closecapture 8
  partialcommit __LOOP18
__BREAK18:
  closecapture 7
  ret

TERMS:
  call __prefix
  opencapture 9
  call TERM
  catch __BREAK19
__LOOP19:
  call TERM
  partialcommit __LOOP19
__BREAK19:
  closecapture 9
  ret

TERM:
  call __prefix
  opencapture 10
  catch __L21
  call SCANMATCHER
  commit __L20
__L21:
  call QUANTIFIEDMATCHER
__L20:
  closecapture 10
  ret

SCANMATCHER:
  call __prefix
  opencapture 11
  catch __L24
  call NOT
  commit __L23
__L24:
  call AND
__L23:
  call MATCHER
  closecapture 11
  ret

QUANTIFIEDMATCHER:
  call __prefix
  opencapture 12
  call MATCHER
  catch __L26
  call QUANTIFIER
  commit __NEXT__
__L26:
  closecapture 12
  ret

QUANTIFIER:
  call __prefix
  opencapture 13
  catch __L28
  call Q_ZEROORONE
  commit __L27
__L28:
  catch __L29
  call Q_ONEORMORE
  commit __L27
__L29:
  catch __L30
  call Q_ZEROORMORE
  commit __L27
__L30:
  catch __L31
  call Q_FROMTO
  commit __L27
__L31:
  catch __L32
  call Q_UNTIL
  commit __L27
__L32:
  catch __L33
  call Q_FROM
  commit __L27
__L33:
  catch __L34
  call Q_SPECIFIC
  commit __L27
__L34:
  call Q_VAR
__L27:
  closecapture 13
  ret

Q_ZEROORONE:
  call __prefix
  opencapture 14
  char 0x3f
  closecapture 14
  ret

Q_ONEORMORE:
  call __prefix
  opencapture 15
  char 0x2b
  closecapture 15
  ret

Q_ZEROORMORE:
  call __prefix
  opencapture 16
  char 0x2a
  closecapture 16
  ret

Q_FROMTO:
  call __prefix
  opencapture 17
  char 0x5e
  opencapture 18
  range 0x30 0x39
__L37:
  catch __BREAK36
__LOOP36:
  range 0x30 0x39
__L38:
  partialcommit __LOOP36
__BREAK36:
  closecapture 18
  char 0x2d
  opencapture 19
  range 0x30 0x39
__L40:
  catch __BREAK39
__LOOP39:
  range 0x30 0x39
__L41:
  partialcommit __LOOP39
__BREAK39:
  closecapture 19
  closecapture 17
  ret

Q_UNTIL:
  call __prefix
  opencapture 20
  char 0x5e
  char 0x2d
  opencapture 21
  range 0x30 0x39
__L43:
  catch __BREAK42
__LOOP42:
  range 0x30 0x39
__L44:
  partialcommit __LOOP42
__BREAK42:
  closecapture 21
  closecapture 20
  ret

Q_FROM:
  call __prefix
  opencapture 22
  char 0x5e
  opencapture 23
  range 0x30 0x39
__L46:
  catch __BREAK45
__LOOP45:
  range 0x30 0x39
__L47:
  partialcommit __LOOP45
__BREAK45:
  closecapture 23
  char 0x2d
  closecapture 22
  ret

Q_SPECIFIC:
  call __prefix
  opencapture 24
  char 0x5e
  opencapture 25
  range 0x30 0x39
__L49:
  catch __BREAK48
__LOOP48:
  range 0x30 0x39
__L50:
  partialcommit __LOOP48
__BREAK48:
  closecapture 25
  closecapture 24
  ret

Q_VAR:
  call __prefix
  opencapture 26
  char 0x5e
  call BOPEN
  call VARREFERENCE
  call BCLOSE
  closecapture 26
  ret

MATCHER:
  call __prefix
  opencapture 27
  catch __L52
  call ANY
  commit __L51
__L52:
  catch __L53
  call SET
  commit __L51
__L53:
  catch __L54
  call STRING
  commit __L51
__L54:
  catch __L55
  call BITMASK
  commit __L51
__L55:
  catch __L56
  call HEXLITERAL
  commit __L51
__L56:
  catch __L57
  call VARCAPTURE
  commit __L51
__L57:
  catch __L58
  call CAPTURE
  commit __L51
__L58:
  catch __L59
  call GROUP
  commit __L51
__L59:
  catch __L60
  call MACRO
  commit __L51
__L60:
  catch __L61
  call ENDFORCE
  commit __L51
__L61:
  catch __L62
  call VARREFERENCE
  commit __L51
__L62:
  catch __L63
  call REFERENCE
  commit __L51
__L63:
  catch __L64
  call LIMITEDCALL
  commit __L51
__L64:
  call ANNOTATION
__L51:
  closecapture 27
  ret

BITMASK:
  call __prefix
  opencapture 28
  char 0x7c
  catch __SET67_0
  range 0x30 0x31
  commit __L67
__SET67_0:
  range 0x5f 0x5f
__L67:
  catch __L66
  counter 1 7
__CTR1:
  catch __SET68_0
  range 0x30 0x31
  commit __L68
__SET68_0:
  range 0x5f 0x5f
__L68:
  partialcommit __NEXT__
  condjump 1 __CTR1
  commit __NEXT__
__L66:
  char 0x7c
  closecapture 28
  ret

VARCAPTURE:
  call __prefix
  opencapture 29
  call CBOPEN
  call COLON
  call IDENT
  call COLON
  call EXPRESSION
  call CBCLOSE
  closecapture 29
  ret

CAPTURE:
  call __prefix
  opencapture 30
  call CBOPEN
  call EXPRESSION
  call CBCLOSE
  closecapture 30
  ret

GROUP:
  call __prefix
  opencapture 31
  call BOPEN
  call EXPRESSION
  call BCLOSE
  closecapture 31
  ret

SET:
  call __prefix
  opencapture 32
  call ABOPEN
  catch __L69
  opencapture 33
  char 0x5e
  closecapture 33
  commit __NEXT__
__L69:
  catch __L72
  opencapture 34
  catch __L74
  char 0x5c
  catch __L76
  catch __SET77_0
  range 0x2d 0x2d
  commit __L77
__SET77_0:
  catch __SET77_1
  range 0x5c 0x5d
  commit __L77
__SET77_1:
  catch __SET77_2
  range 0x6e 0x6e
  commit __L77
__SET77_2:
  catch __SET77_3
  range 0x72 0x72
  commit __L77
__SET77_3:
  catch __SET77_4
  range 0x74 0x74
  commit __L77
__SET77_4:
  range 0x76 0x76
__L77:
  commit __L75
__L76:
  char 0x78
  counter 2 2
__CTR2:
  catch __SET79_0
  range 0x30 0x39
  commit __L79
__SET79_0:
  catch __SET79_1
  range 0x41 0x46
  commit __L79
__SET79_1:
  range 0x61 0x66
__L79:
  condjump 2 __CTR2
__L75:
  commit __L73
__L74:
  catch __SET81_0
  range 0x00 0x5b
  commit __L81
__SET81_0:
  range 0x5e 0xff
__L81:
__L73:
  closecapture 34
  char 0x2d
  opencapture 35
  catch __L83
  char 0x5c
  catch __L85
  catch __SET86_0
  range 0x2d 0x2d
  commit __L86
__SET86_0:
  catch __SET86_1
  range 0x5c 0x5d
  commit __L86
__SET86_1:
  catch __SET86_2
  range 0x6e 0x6e
  commit __L86
__SET86_2:
  catch __SET86_3
  range 0x72 0x72
  commit __L86
__SET86_3:
  catch __SET86_4
  range 0x74 0x74
  commit __L86
__SET86_4:
  range 0x76 0x76
__L86:
  commit __L84
__L85:
  char 0x78
  counter 3 2
__CTR3:
  catch __SET88_0
  range 0x30 0x39
  commit __L88
__SET88_0:
  catch __SET88_1
  range 0x41 0x46
  commit __L88
__SET88_1:
  range 0x61 0x66
__L88:
  condjump 3 __CTR3
__L84:
  commit __L82
__L83:
  catch __SET90_0
  range 0x00 0x5b
  commit __L90
__SET90_0:
  range 0x5e 0xff
__L90:
__L82:
  closecapture 35
  commit __L71
__L72:
  opencapture 36
  catch __L93
  char 0x5c
  catch __L95
  catch __SET96_0
  range 0x2d 0x2d
  commit __L96
__SET96_0:
  catch __SET96_1
  range 0x5c 0x5d
  commit __L96
__SET96_1:
  catch __SET96_2
  range 0x6e 0x6e
  commit __L96
__SET96_2:
  catch __SET96_3
  range 0x72 0x72
  commit __L96
__SET96_3:
  catch __SET96_4
  range 0x74 0x74
  commit __L96
__SET96_4:
  range 0x76 0x76
__L96:
  commit __L94
__L95:
  char 0x78
  counter 4 2
__CTR4:
  catch __SET98_0
  range 0x30 0x39
  commit __L98
__SET98_0:
  catch __SET98_1
  range 0x41 0x46
  commit __L98
__SET98_1:
  range 0x61 0x66
__L98:
  condjump 4 __CTR4
__L94:
  commit __L92
__L93:
  catch __SET100_0
  range 0x00 0x5b
  commit __L100
__SET100_0:
  range 0x5e 0xff
__L100:
__L92:
  closecapture 36
__L71:
  catch __BREAK70
__LOOP70:
  catch __L102
  opencapture 34
  catch __L104
  char 0x5c
  catch __L106
  catch __SET107_0
  range 0x2d 0x2d
  commit __L107
__SET107_0:
  catch __SET107_1
  range 0x5c 0x5d
  commit __L107
__SET107_1:
  catch __SET107_2
  range 0x6e 0x6e
  commit __L107
__SET107_2:
  catch __SET107_3
  range 0x72 0x72
  commit __L107
__SET107_3:
  catch __SET107_4
  range 0x74 0x74
  commit __L107
__SET107_4:
  range 0x76 0x76
__L107:
  commit __L105
__L106:
  char 0x78
  counter 5 2
__CTR5:
  catch __SET109_0
  range 0x30 0x39
  commit __L109
__SET109_0:
  catch __SET109_1
  range 0x41 0x46
  commit __L109
__SET109_1:
  range 0x61 0x66
__L109:
  condjump 5 __CTR5
__L105:
  commit __L103
__L104:
  catch __SET111_0
  range 0x00 0x5b
  commit __L111
__SET111_0:
  range 0x5e 0xff
__L111:
__L103:
  closecapture 34
  char 0x2d
  opencapture 35
  catch __L113
  char 0x5c
  catch __L115
  catch __SET116_0
  range 0x2d 0x2d
  commit __L116
__SET116_0:
  catch __SET116_1
  range 0x5c 0x5d
  commit __L116
__SET116_1:
  catch __SET116_2
  range 0x6e 0x6e
  commit __L116
__SET116_2:
  catch __SET116_3
  range 0x72 0x72
  commit __L116
__SET116_3:
  catch __SET116_4
  range 0x74 0x74
  commit __L116
__SET116_4:
  range 0x76 0x76
__L116:
  commit __L114
__L115:
  char 0x78
  counter 6 2
__CTR6:
  catch __SET118_0
  range 0x30 0x39
  commit __L118
__SET118_0:
  catch __SET118_1
  range 0x41 0x46
  commit __L118
__SET118_1:
  range 0x61 0x66
__L118:
  condjump 6 __CTR6
__L114:
  commit __L112
__L113:
  catch __SET120_0
  range 0x00 0x5b
  commit __L120
__SET120_0:
  range 0x5e 0xff
__L120:
__L112:
  closecapture 35
  commit __L101
__L102:
  opencapture 36
  catch __L123
  char 0x5c
  catch __L125
  catch __SET126_0
  range 0x2d 0x2d
  commit __L126
__SET126_0:
  catch __SET126_1
  range 0x5c 0x5d
  commit __L126
__SET126_1:
  catch __SET126_2
  range 0x6e 0x6e
  commit __L126
__SET126_2:
  catch __SET126_3
  range 0x72 0x72
  commit __L126
__SET126_3:
  catch __SET126_4
  range 0x74 0x74
  commit __L126
__SET126_4:
  range 0x76 0x76
__L126:
  commit __L124
__L125:
  char 0x78
  counter 7 2
__CTR7:
  catch __SET128_0
  range 0x30 0x39
  commit __L128
__SET128_0:
  catch __SET128_1
  range 0x41 0x46
  commit __L128
__SET128_1:
  range 0x61 0x66
__L128:
  condjump 7 __CTR7
__L124:
  commit __L122
__L123:
  catch __SET130_0
  range 0x00 0x5b
  commit __L130
__SET130_0:
  range 0x5e 0xff
__L130:
__L122:
  closecapture 36
__L101:
  partialcommit __LOOP70
__BREAK70:
  call ABCLOSE
  closecapture 32
  ret

VARREFERENCE:
  call __prefix
  opencapture 37
  char 0x24
  catch __L132
  call IDENT
  commit __L131
__L132:
  call NUMBER
__L131:
  closecapture 37
  ret

REFERENCE:
  call __prefix
  opencapture 38
  call IDENT
  catch __L134
  call LEFTARROW
  failtwice
__L134:
  closecapture 38
  ret

LIMITEDCALL:
  call __prefix
  opencapture 39
  char 0x3c
  char 0x3a
  char 0x24
  call IDENT
  call COLON
  call BIT
  call COLON
  call NUMBER
  call COLON
  call IDENT
  catch __BREAK135
__LOOP135:
  catch __MACRO136_1
  char 0x20
  commit __L136
__MACRO136_1:
  range 0x07 0x0d
__L136:
  partialcommit __LOOP135
__BREAK135:
  char 0x3e
  closecapture 39
  ret

LEFTARROW:
  call __prefix
  opencapture 40
  char 0x3c
  char 0x2d
  closecapture 40
  ret

NOT:
  call __prefix
  opencapture 41
  char 0x21
  closecapture 41
  ret

AND:
  call __prefix
  opencapture 42
  char 0x26
  closecapture 42
  ret

MACRO:
  call __prefix
  opencapture 43
  char 0x25
  catch __SET137_0
  range 0x41 0x5a
  commit __L137
__SET137_0:
  range 0x61 0x7a
__L137:
  catch __BREAK138
__LOOP138:
  catch __SET139_0
  range 0x30 0x39
  commit __L139
__SET139_0:
  catch __SET139_1
  range 0x41 0x5a
  commit __L139
__SET139_1:
  range 0x61 0x7a
__L139:
  partialcommit __LOOP138
__BREAK138:
  closecapture 43
  ret

ENDFORCE:
  call __prefix
  opencapture 44
  char 0x5f
  char 0x5f
  char 0x65
  char 0x6e
  char 0x64
  call S
  call NUMBER
  closecapture 44
  ret

ANNOTATION:
  call __prefix
  opencapture 45
  char 0x40
  char 0x40
  call IDENT
  opencapture 46
  catch __BREAK140
__LOOP140:
  catch __SET141_0
  range 0x00 0x09
  commit __L141
__SET141_0:
  range 0x0b 0xff
__L141:
  partialcommit __LOOP140
__BREAK140:
  closecapture 46
  char 0x0a
  closecapture 45
  ret

HEXLITERAL:
  call __prefix
  opencapture 47
  char 0x30
  char 0x78
  counter 8 2
__CTR8:
  catch __SET142_0
  range 0x30 0x39
  commit __L142
__SET142_0:
  catch __SET142_1
  range 0x41 0x46
  commit __L142
__SET142_1:
  range 0x61 0x66
__L142:
  condjump 8 __CTR8
  closecapture 47
  ret

NUMBER:
  call __prefix
  opencapture 48
  range 0x30 0x39
__L144:
  catch __BREAK143
__LOOP143:
  range 0x30 0x39
__L145:
  partialcommit __LOOP143
__BREAK143:
  closecapture 48
  ret

STRING:
  call __prefix
  opencapture 49
  call STRINGLITERAL
  catch __L146
  char 0x69
  commit __NEXT__
__L146:
  closecapture 49
  ret

OR:
  call __prefix
  opencapture 50
  char 0x2f
  closecapture 50
  ret

ANY:
  call __prefix
  opencapture 51
  char 0x2e
  closecapture 51
  ret

STRINGLITERAL:
  call __prefix
  opencapture 52
  char 0x27
  opencapture 53
  catch __BREAK147
__LOOP147:
  catch __L149
  char 0x5c
  catch __L151
  catch __SET152_0
  range 0x27 0x27
  commit __L152
__SET152_0:
  catch __SET152_1
  range 0x5c 0x5c
  commit __L152
__SET152_1:
  catch __SET152_2
  range 0x6e 0x6e
  commit __L152
__SET152_2:
  catch __SET152_3
  range 0x72 0x72
  commit __L152
__SET152_3:
  catch __SET152_4
  range 0x74 0x74
  commit __L152
__SET152_4:
  range 0x76 0x76
__L152:
  commit __L150
__L151:
  char 0x78
  counter 9 2
__CTR9:
  catch __SET154_0
  range 0x30 0x39
  commit __L154
__SET154_0:
  catch __SET154_1
  range 0x41 0x46
  commit __L154
__SET154_1:
  range 0x61 0x66
__L154:
  condjump 9 __CTR9
__L150:
  commit __L148
__L149:
  catch __SET156_0
  range 0x00 0x26
  commit __L156
__SET156_0:
  catch __SET156_1
  range 0x28 0x5b
  commit __L156
__SET156_1:
  range 0x5d 0xff
__L156:
__L148:
  partialcommit __LOOP147
__BREAK147:
  closecapture 53
  char 0x27
  closecapture 52
  ret

BIT:
  call __prefix
  opencapture 54
  range 0x30 0x31
__L157:
  closecapture 54
  ret

IDENT:
  call __prefix
  opencapture 55
  catch __SET158_0
  range 0x41 0x5a
  commit __L158
__SET158_0:
  catch __SET158_1
  range 0x5f 0x5f
  commit __L158
__SET158_1:
  range 0x61 0x7a
__L158:
  catch __L159
  counter 11 63
__CTR11:
  catch __SET160_0
  range 0x30 0x39
  commit __L160
__SET160_0:
  catch __SET160_1
  range 0x41 0x5a
  commit __L160
__SET160_1:
  catch __SET160_2
  range 0x5f 0x5f
  commit __L160
__SET160_2:
  range 0x61 0x7a
__L160:
  partialcommit __NEXT__
  condjump 11 __CTR11
  commit __NEXT__
__L159:
  closecapture 55
  ret

BOPEN:
  call __prefix
  opencapture 56
  char 0x28
  closecapture 56
  ret

BCLOSE:
  call __prefix
  opencapture 57
  char 0x29
  closecapture 57
  ret

CBOPEN:
  call __prefix
  opencapture 58
  char 0x7b
  closecapture 58
  ret

CBCLOSE:
  call __prefix
  opencapture 59
  char 0x7d
  closecapture 59
  ret

ABOPEN:
  call __prefix
  opencapture 60
  char 0x5b
  closecapture 60
  ret

ABCLOSE:
  call __prefix
  opencapture 61
  char 0x5d
  closecapture 61
  ret

COLON:
  call __prefix
  opencapture 62
  char 0x3a
  closecapture 62
  ret

SEMICOLON:
  call __prefix
  opencapture 63
  char 0x3b
  closecapture 63
  ret

