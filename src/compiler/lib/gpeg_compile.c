/**
 * This file is part of GPEG, a parsing environment

Copyright (c) 2026, Kees-Jan Hermans <kees.jan.hermans@gmail.com>
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:
    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in the
      documentation and/or other materials provided with the distribution.
    * Neither the name of the organization nor the
      names of its contributors may be used to endorse or promote products
      derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL the copyright holder BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

 *
 * \file
 * \brief
 */

#include <gpeg/compiler/lib.h>
#include <gpeg/engine/gpeg_engine.h>

static
#include <gpeg/compiler/grammar_bytecode.h>

#include <gpeg/engine/release.h>

struct compilestate
{
  unsigned      flags;
  unsigned      label;
  unsigned      counter;
  unsigned      capture;
  int           prefixset;
  int           firstrule;
  const vec_t*  input;
  vec_t*        assembly;
  vec_t*        error;
  FILE*         slotmap;
  const char*   rulename;
  unsigned      rulecapture;
  str2int_map_t variables;
  gpege_node_t* dot_is;
};

static
int gpeg_compile_rule
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  char* rulename;
  (void)i;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    rulename = (char*)(node->children.list[ 0 ]->vec.data);
    if (0 == strncmp(rulename, "__", 2)
        && strcmp(rulename, "__prefix")
        && strcmp(rulename, "__dot_is"))
    {
      vec_printf(state->error,
        "Warning: using 2-underscore-prefixed rulenames may clash "
        "with the compiler's own internal namespace ('%s').\n"
        , rulename
      );
    }
    if (!(state->firstrule)
        && strcmp(rulename, "__prefix")
        && strcmp(rulename, "__dot_is"))
    {
      state->firstrule = 1;
      vec_printf(state->assembly,
        "__main:\n"
        "  call %s\n"
        "  ret\n"
        "\n"
        , rulename
      );
    }
    vec_printf(state->assembly, "%s:\n", rulename);
    if (state->flags & GPEGC_FLG_ANNOTATE) {
      unsigned yx[ 2 ] = { 0 };
      int p = strxypos((char*)(state->input->data), node->offset, yx); (void)p;
      vec_printf(state->assembly,
        "@@rule: lineno=%u, name=%s\n"
        , yx[ 0 ]
        , rulename
      );
    }
    if (state->prefixset) {
      vec_printf(state->assembly, "  call __prefix\n");
    }
    if (0 == strcmp(rulename, "__dot_is")) {
      state->dot_is = node->children.list[ 2 ];
    } else if (0 == strcmp(rulename, "__prefix")) {
      state->prefixset = 1;
    } else if (state->flags & GPEGC_FLG_AUTOCAPTURE) {
      unsigned capture = ++(state->capture);
      vec_append(vec, &capture, sizeof(capture));
      vec_printf(state->assembly, "  opencapture %u\n", capture);
      if (state->slotmap) {
        fprintf(state->slotmap, "#define SLOT_%s %u\n", rulename, capture);
      }
    }
    state->rulename = rulename;
    state->rulecapture = 0;
    //state->variables.count = 0;
    break;
  case GPEG_FNC_POSTNODE:
    if (state->flags & GPEGC_FLG_AUTOCAPTURE) {
      unsigned* capture = (unsigned*)(vec->data);
      if (capture) {
        vec_printf(state->assembly, "  closecapture %u\n", *capture);
      }
    }
    vec_printf(state->assembly, "  ret\n\n");
    break;
  }
  return 0;
}

static
int gpeg_compile_expr
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  unsigned* labels;

  if (node->children.count > 1) {
    switch (phase) {
    case GPEG_FNC_PRENODE:
      {
        unsigned label = (state->label)++;
        vec_append(vec, &label, sizeof(label));
      }
      break;
    case GPEG_FNC_PRECHILD:
      {
        unsigned label = (state->label)++;
        vec_append(vec, &label, sizeof(label));
        labels = (unsigned*)(vec->data);
        if (i + 1 < node->children.count) {
          vec_printf(state->assembly,
            "  catch __L%u\n"
            , labels[ (vec->size / sizeof(unsigned)) - 1 ]);
        }
      }
      break;
    case GPEG_FNC_POSTCHILD:
      labels = (unsigned*)(vec->data);
      if (i + 1 < node->children.count) {
        vec_printf(state->assembly,
          "  commit __L%u\n"
          "__L%u:\n"
          , labels[ 0 ]
          , labels[ (vec->size / sizeof(unsigned)) - 1 ]
        );
      }
      break;
    case GPEG_FNC_POSTNODE:
      labels = (unsigned*)(vec->data);
      vec_printf(state->assembly,
        "__L%u:\n"
        , labels[ 0 ]
      );
      break;
    }
  }
  return 0;
}

static
int gpeg_compile_call
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  char* rulename = (char*)(node->children.list[ 0 ]->vec.data);
  (void)i;
  (void)vec;

  if (phase == GPEG_FNC_PRENODE) {
    vec_printf(state->assembly, "  call %s\n", rulename);
  }
  return 0;
}

static
int gpeg_compile_string
  (gpege_node_t* node, unsigned phase, unsigned _i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)_i;
  (void)vec;
  int nocase = 0;

  if (phase == GPEG_FNC_PRENODE) {
    if (node->children.list[ 0 ]->children.count == 0) {
      return 0;
    }
    vec_t* string = &(node->children.list[ 0 ]->children.list[ 0 ]->vec);
    if (node->vec.data[ node->vec.size-1 ] == 'i') {
      nocase = 1;
    }
    for (unsigned i=0; i < string->size; i++) {
      unsigned char c = string->data[ i ];
      switch (c) {
      case '\\':
        if (i < string->size-1) {
          ++i;
          switch (c = string->data[ i ]) {
          case 'n':
            vec_printf(state->assembly, "  char 0x0a\n");
            break;
          case 'r':
            vec_printf(state->assembly, "  char 0x0d\n");
            break;
          case 't':
            vec_printf(state->assembly, "  char 0x09\n");
            break;
          case 'v':
            vec_printf(state->assembly, "  char 0x0b\n");
            break;
          case 'x':
            if (i < string->size-2) {
              vec_printf(state->assembly,
                "  char 0x%-.*s\n", 2, &(string->data[ i + 1 ]));
            }
            i += 2;
            break;
          default:
            vec_printf(state->assembly, "  char 0x%.2x\n", c);
          }
        } else {
          if (state->error) {
            vec_printf(state->error,
              "Error in escape sequence: backslash before end.\n"
            );
          }
          RETURN_ERR(GPEGC_ERR_ESCAPE);
        }
        break;
      default:
        if (nocase && c >= 'a' && c <= 'z') {
          vec_printf(state->assembly,
            "  bitmask false 8 %.2x %.2x ff\n", c-32, c);
        } else if (nocase && c >= 'A' && c <= 'Z') {
          vec_printf(state->assembly,
            "  bitmask false 8 %.2x %.2x ff\n", c, c+32);
        } else {
          vec_printf(state->assembly,
            "  char 0x%.2x\n", c);
        }
      }
    }
  }
  return 0;
}

static
void gpeg_compile_q_01_pre
  (struct compilestate* state, vec_t* vec)
{
  unsigned label = (state->label)++;
  vec_append(vec, &label, sizeof(label));
  vec_printf(state->assembly,
    "  catch __L%u\n"
    , label
  );
}

static
void gpeg_compile_q_01_post
  (struct compilestate* state, vec_t* vec)
{
  unsigned* label = (unsigned*)(vec->data);
  vec_printf(state->assembly,
    "  commit __NEXT__\n"
    "__L%u:\n"
    , *label
  );
}

static
void gpeg_compile_q_0p_pre
  (struct compilestate* state, vec_t* vec)
{
  unsigned label = (state->label)++;
  vec_append(vec, &label, sizeof(label));
  vec_printf(state->assembly,
    "  catch __BREAK%u\n"
    "__LOOP%u:\n"
    , label
    , label
  );
}

static
void gpeg_compile_q_0p_post
  (struct compilestate* state, vec_t* vec)
{
  unsigned* label = (unsigned*)(vec->data);
  vec_printf(state->assembly,
    "  partialcommit __LOOP%u\n"
    "__BREAK%u:\n"
    , *label
    , *label
  );
}

static
int gpeg_compile_q_1p_pre
  (gpege_node_t* node, struct compilestate* state, vec_t* vec)
{
  unsigned label = (state->label)++;

  vec_append(vec, &label, sizeof(label));
  CHECK(gpeg_node_run(node->children.list[ 0 ]));
  vec_printf(state->assembly,
    "  catch __BREAK%u\n"
    "__LOOP%u:\n"
    , label
    , label
  );
  return 0;
}

static
void gpeg_compile_q_1p_post
  (struct compilestate* state, vec_t* vec)
{
  unsigned* label = (unsigned*)(vec->data);

  vec_printf(state->assembly,
    "  partialcommit __LOOP%u\n"
    "__BREAK%u:\n"
    , *label
    , *label
  );
}

static
int gpeg_compile_q_ft_pre
  (
    gpege_node_t* node,
    struct compilestate* state,
    vec_t* vec,
    vec_t* fromstr,
    vec_t* untilstr
  )
{
  unsigned label = (state->label)++;
  unsigned counter0 = (state->counter)++;
  unsigned counter1 = (state->counter)++;
  unsigned from = atoi((char*)(fromstr->data));
  unsigned until = atoi((char*)(untilstr->data));

  if (until == 0 || until < from) {
    if (state->error) {
      vec_printf(state->error,
        "Error in range; until zero or until smaller than from (have %u-%u).\n"
        , from
        , until
      );
    }
    RETURN_ERR(GPEGC_ERR_RANGE);
  }
  vec_append(vec, &label, sizeof(label));
  vec_append(vec, &counter1, sizeof(counter1));
  switch (from) {
  case 0:
    break;
  case 1:
    CHECK(gpeg_node_run(node->children.list[ 0 ]));
    break;
  default:
    if (state->flags & GPEGC_FLG_NOCOUNTER || from < 4) {
      for (unsigned i=0; i < from; i++) {
        CHECK(gpeg_node_run(node->children.list[ 0 ]));
      }
    } else {
      vec_printf(state->assembly,
        "  counter %u %u\n"
        "CTR%u:\n"
        , counter0
        , from
        , counter0
      );
      CHECK(gpeg_node_run(node->children.list[ 0 ]));
      vec_printf(state->assembly,
        "  condjump %u CTR%u\n"
        , counter0
        , counter0
      );
    }
    break;
  }
  unsigned remainder = until - from;
  if (remainder) {
    if (state->flags & GPEGC_FLG_NOCOUNTER || remainder < 3) {
      vec_printf(state->assembly,
        "  catch __L%u\n"
        , label
      );
      for (unsigned i=0; i < remainder; i++) {
        CHECK(gpeg_node_run(node->children.list[ 0 ]));
        if (i + 1 < remainder) {
          vec_printf(state->assembly,
            "  partialcommit __NEXT__\n"
          );
        } else {
          vec_printf(state->assembly,
            "  commit __NEXT__\n"
          );
        }
      }
      vec_printf(state->assembly,
        "__L%u:\n"
        , label
      );
      return GPEGE_ERR_NOFURTHERPROC;
    } else {
      vec_printf(state->assembly,
        "  catch __L%u\n"
        "  counter %u %u\n"
        "__CTR%u:\n"
        , label
        , counter1
        , until - from
        , counter1
      );
    }
  }
  return 0;
}

static
void gpeg_compile_q_ft_post
  (
    struct compilestate* state,
    vec_t* vec
  )
{
  unsigned* label = (unsigned*)(vec->data);
  unsigned counter1 = label[ 1 ];

  vec_printf(state->assembly,
    "  partialcommit __NEXT__\n"
    "  condjump %u __CTR%u\n"
    "  commit __NEXT__\n"
    "__L%u:\n"
    , counter1
    , counter1
    , *label
  );
}

static
int gpeg_compile_q_fr_pre
  (
    gpege_node_t* node,
    struct compilestate* state,
    vec_t* vec,
    vec_t* fromstr
  )
{
  unsigned label = (state->label)++;
  unsigned counter = (state->counter)++;
  unsigned from = atoi((char*)(fromstr->data));

  if (state->flags & GPEGC_FLG_NOCOUNTER) {
    for (unsigned i=0; i < from; i++) {
      CHECK(gpeg_node_run(node->children.list[ 0 ]));
    }
    vec_printf(state->assembly,
      "  catch __L%u\n"
      "__PART%u:\n"
      , label
      , label
    );
    CHECK(gpeg_node_run(node->children.list[ 0 ]));
    vec_printf(state->assembly,
      "  partialcommit __PART%u\n"
      "__L%u:\n"
      , label
      , label
    );
    return GPEGE_ERR_NOFURTHERPROC;
  } else {
    vec_append(vec, &label, sizeof(label));
    if (from) {
      vec_printf(state->assembly,
        "  counter %u %u\n"
        "__CTR%u:\n"
        , counter
        , from
        , counter
      );
      CHECK(gpeg_node_run(node->children.list[ 0 ]));
      vec_printf(state->assembly,
        "  condjump %u __CTR%u\n"
        , counter
        , counter
      );
    }
    vec_printf(state->assembly,
      "  catch __L%u\n"
      "__LOOP%u:\n"
      , label
      , label
    );
    return 0;
  }
}

static
void gpeg_compile_q_fr_post
  (
    struct compilestate* state,
    vec_t* vec
  )
{
  unsigned* label = (unsigned*)(vec->data);
  vec_printf(state->assembly,
    "  partialcommit __LOOP%u\n"
    "__L%u:\n"
    , *label
    , *label
  );
}

static
int gpeg_compile_q_un_pre
  (gpege_node_t* node, struct compilestate* state, vec_t* vec, vec_t* n)
{
  unsigned counter = (state->counter)++;
  unsigned label = (state->label)++;
  unsigned until = atoi((char*)(n->data));

  if (until == 0) {
    if (state->error) {
      vec_printf(state->error,
        "Error in range; until zero.\n"
      );
    }
    RETURN_ERR(GPEGC_ERR_RANGE);
  }

  if (state->flags & GPEGC_FLG_NOCOUNTER) {
    vec_printf(state->assembly,
      "  catch __L%u\n"
      , label
    );
    for (unsigned i=0; i < until; i++) {
      CHECK(gpeg_node_run(node->children.list[ 0 ]));
      if (i + 1 < until) {
        vec_printf(state->assembly,
          "  partialcommit __NEXT__\n"
        );
      } else {
        vec_printf(state->assembly,
          "  commit __NEXT__\n"
        );
      }
    }
    vec_printf(state->assembly,
      "__L%u:\n"
      , label
    );
    return GPEGE_ERR_NOFURTHERPROC;
  } else {
    vec_append(vec, &label, sizeof(label));
    vec_append(vec, &counter, sizeof(counter));
    vec_printf(state->assembly,
      "  catch __L%u\n"
      "  counter %u %u\n"
      "__CTR%u:\n"
      , label
      , counter
      , until
      , counter
    );
    return 0;
  }
}

static
void gpeg_compile_q_un_post
  (struct compilestate* state, vec_t* vec)
{
  unsigned* label = (unsigned*)(vec->data);
  unsigned counter = label[ 1 ];

  vec_printf(state->assembly,
    "  partialcommit __NEXT__\n"
    "  condjump %u __CTR%u\n"
    "  commit __NEXT__\n"
    "__L%u:\n"
    , counter
    , counter
    , *label
  );
}

static
int gpeg_compile_q_sp_pre
  (gpege_node_t* node, struct compilestate* state, vec_t* vec, vec_t* n)
{
  unsigned counter = (state->counter)++;
  unsigned counts = atoi((char*)(n->data));

  if (state->flags & GPEGC_FLG_NOCOUNTER) {
    for (unsigned i=0; i < counts; i++) {
      CHECK(gpeg_node_run(node->children.list[ 0 ]));
    }
    return GPEGE_ERR_NOFURTHERPROC;
  } else {
    vec_append(vec, &counter, sizeof(counter));
    vec_printf(state->assembly,
      "  counter %u %u\n"
      "__CTR%u:\n"
      , counter
      , counts
      , counter
    );
    return 0;
  }
}

static
void gpeg_compile_q_sp_post
  (struct compilestate* state, vec_t* vec)
{
  unsigned* counter = (unsigned*)(vec->data);
  vec_printf(state->assembly,
    "  condjump %u __CTR%u\n"
    , *counter
    , *counter
  );
}

static
int gpeg_compile_q
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)i;

  if (node->children.count == 2) {
    gpege_node_t* quant = node->children.list[ 1 ]->children.list[ 0 ];
    switch (phase) {
    case GPEG_FNC_PRENODE:
      switch (quant->type) {
      case SLOT_Q_ZEROORONE:
        gpeg_compile_q_01_pre(state, vec);
        break;
      case SLOT_Q_ONEORMORE:
        CHECK(gpeg_compile_q_1p_pre(node, state, vec));
        break;
      case SLOT_Q_ZEROORMORE:
        gpeg_compile_q_0p_pre(state, vec);
        break;
      case SLOT_Q_FROMTO:
        CHECK(
          gpeg_compile_q_ft_pre(
            node,
            state,
            vec,
            &(quant->children.list[ 0 ]->vec),
            &(quant->children.list[ 1 ]->vec)
          )
        );
        break;
      case SLOT_Q_UNTIL:
        CHECK(
          gpeg_compile_q_un_pre(
            node,
            state,
            vec,
            &(quant->children.list[ 0 ]->vec)
          )
        );
        break;
      case SLOT_Q_FROM:
        CHECK(
          gpeg_compile_q_fr_pre(
            node,
            state,
            vec,
            &(quant->children.list[ 0 ]->vec)
          )
        );
        break;
      case SLOT_Q_SPECIFIC:
        CHECK(
          gpeg_compile_q_sp_pre(
            node,
            state,
            vec,
            &(quant->children.list[ 0 ]->vec)
          )
        );
        break;
      }
      break;
    case GPEG_FNC_POSTNODE:
      switch (quant->type) {
      case SLOT_Q_ZEROORONE:
        gpeg_compile_q_01_post(state, vec);
        break;
      case SLOT_Q_ONEORMORE:
        gpeg_compile_q_1p_post(state, vec);
        break;
      case SLOT_Q_ZEROORMORE:
        gpeg_compile_q_0p_post(state, vec);
        break;
      case SLOT_Q_FROMTO:
        gpeg_compile_q_ft_post(state, vec);
        break;
      case SLOT_Q_UNTIL:
        gpeg_compile_q_un_post(state, vec);
        break;
      case SLOT_Q_FROM:
        gpeg_compile_q_fr_post(
          state,
          vec
        );
        break;
      case SLOT_Q_SPECIFIC:
        gpeg_compile_q_sp_post(state, vec);
        break;
      }
      break;
    }
  }
  return 0;
}

static
int gpeg_compile_notand
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)i;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      unsigned label = (state->label)++;
      vec_append(vec, &label, sizeof(label));
      vec_printf(state->assembly,
        "  catch __L%u\n"
        , label
      );
    }
    break;
  case GPEG_FNC_POSTNODE:
    if (node->children.list[ 0 ]->type == SLOT_NOT) {
      unsigned* label = (unsigned*)(vec->data);
      vec_printf(state->assembly,
        "  failtwice\n"
        "__L%u:\n"
        , *label
      );
    } else if (node->children.list[ 0 ]->type == SLOT_AND) {
      unsigned* label = (unsigned*)(vec->data);
      vec_printf(state->assembly,
        "  backcommit __OUT%u\n"
        "__L%u:\n"
        "  fail\n"
        "__OUT%u:\n"
        , *label
        , *label
        , *label
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_any
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  if (phase == GPEG_FNC_PRENODE) {
    if (state->dot_is) {
      vec_printf(state->assembly,
        "  call __dot_is\n"
      );
    } else {
      vec_printf(state->assembly,
        "  any\n"
      );
    }
  }
  return 0;
}

static
uint8_t dehex
  (char* hex)
{
  uint8_t result = 0;
  if (hex[ 0 ] >= 'a' && hex[ 0 ] <= 'f') {
    result |= ((10 + hex[ 0 ] - 'a') << 4);
  } else if (hex[ 0 ] >= 'A' && hex[ 0 ] <= 'F') {
    result |= ((10 + hex[ 0 ] - 'A') << 4);
  } else if (hex[ 0 ] >= '0' && hex[ 0 ] <= '9') {
    result |= ((hex[ 0 ] - '0') << 4);
  }
  if (hex[ 1 ] >= 'a' && hex[ 1 ] <= 'f') {
    result |= (10 + hex[ 1 ] - 'a');
  } else if (hex[ 1 ] >= 'A' && hex[ 1 ] <= 'F') {
    result |= (10 + hex[ 1 ] - 'A');
  } else if (hex[ 1 ] >= '0' && hex[ 1 ] <= '9') {
    result |= (hex[ 1 ] - '0');
  }
  return result;
}

static
uint8_t range_unescape
  (char* str)
{
  if (strlen(str) == 1) {
    return *str;
  } else if (*str == '\\') {
    switch (str[ 1 ]) {
    case 'n': return 0x0a;
    case 'r': return 0x0d;
    case 't': return 0x09;
    case 'v': return 0x0b;
    case 'x': return dehex(&(str[2]));
    default: return str[1];
    }
  } else {
    return 0;
  }
}

static inline
void setbit
  (uint8_t* bits, unsigned bit)
{
  bits[ bit / 8 ] |= (1 << (bit % 8));
}

static inline
void unsetbit
  (uint8_t* bits, unsigned bit)
{
  bits[ bit / 8 ] &= ~(1 << (bit % 8));
}

static inline
int bitset
  (uint8_t* bits, unsigned bit)
{
  return (bits[ bit / 8 ] & (1 << (bit % 8))) ? 1 : 0;
}

static
int gpeg_compile_ranges
  (gpege_node_t* node, struct compilestate* state, int negative)
{
  uint8_t bits[ 32 ];
  unsigned label = (state->label)++;

  if (negative) {
    memset(bits, 0xff, sizeof(bits));
  } else {
    memset(bits, 0x00, sizeof(bits));
  }
  for (unsigned i=0; i < node->children.count; i++) {
    gpege_node_t* child = node->children.list[ i ];
    switch (child->type) {
    case SLOT_SET_1:
      {
        gpege_node_t* child1 = node->children.list[ ++i ];
        unsigned char from = range_unescape((char*)(child->vec.data));
        unsigned char until = range_unescape((char*)(child1->vec.data));
        for (unsigned j=from; j <= until; j++) {
          if (negative) {
            unsetbit(bits, j);
          } else {
            setbit(bits, j);
          }
        }
      }
      break;
    case SLOT_SET_3:
      {
        unsigned char chr = range_unescape((char*)(child->vec.data));
        if (negative) {
          unsetbit(bits, chr);
        } else {
          setbit(bits, chr);
        }
      }
      break;
    }
  }
  int on = 0;
  int seenbits = 0;
  uint8_t range[ 2 ] = { 0, 0 };
  unsigned rangecount = 0;
  for (unsigned i=0; i < 256; i++) {
    if (bitset(bits, i) && !on) {
      seenbits = 1;
      if (range[ 1 ]) {
        vec_printf(state->assembly,
          "  catch __SET%u_%u\n"
          "  range 0x%.2x 0x%.2x\n"
          "  commit __L%u\n"
          "__SET%u_%u:\n"
          , label
          , rangecount
          , range[ 0 ]
          , range[ 1 ]
          , label
          , label
          , rangecount
        );
        ++rangecount;
      }
      on = 1;
      range[ 0 ] = i;
      range[ 1 ] = 0;
    } else if (!bitset(bits, i) && on) {
      on = 0;
      range[ 1 ] = i-1;
    }
  }
  if (!seenbits) {
    if (state->error) {
      vec_printf(state->error,
        "Error in set; empty.\n"
      );
    }
    RETURN_ERR(GPEGC_ERR_SET);
  }
  if (!range[ 1 ]) {
    range[ 1 ] = 255;
  }
  vec_printf(state->assembly,
    "  range 0x%.2x 0x%.2x\n"
    "__L%u:\n"
    , range[ 0 ]
    , range[ 1 ]
    , label
  );
  return 0;
}

static
int gpeg_compile_set
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  if (phase == GPEG_FNC_PRENODE) {
    if (node->children.list[ 1 ]->type == SLOT_SET_0) {
      CHECK(gpeg_compile_ranges(node, state, 1));
    } else {
      CHECK(gpeg_compile_ranges(node, state, 0));
    }
  }
  return 0;
}

static
int gpeg_compile_macro
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  unsigned label;
  (void)node;
  (void)i;
  (void)vec;

  if (phase == GPEG_FNC_PRENODE) {
    label = (state->label)++;
    if (0 == strcmp((char*)(node->vec.data), "%s")) {
      vec_printf(state->assembly,
        "  catch __MACRO%u_1\n"
        "  char 0x20\n"
        "  commit __L%u\n"
        "__MACRO%u_1:\n"
        "  range 0x07 0x0d\n"
        "__L%u:\n"
        , label
        , label
        , label
        , label
      );
    } else if (0 == strcmp((char*)(node->vec.data), "%w")) {
      vec_printf(state->assembly,
        "  catch __MACRO%u_1\n"
        "  range 0x41 0x5a\n"
        "  commit __L%u\n"
        "__MACRO%u_1:\n"
        "  range 0x61 0x7a\n"
        "__L%u:\n"
        , label
        , label
        , label
        , label
      );
    } else if (0 == strcmp((char*)(node->vec.data), "%a")) {
      vec_printf(state->assembly,
        "  catch __MACRO%u_1\n"
        "  range 0x41 0x5a\n"
        "  commit __L%u\n"
        "__MACRO%u_1:\n"
        "  catch __MACRO%u_2\n"
        "  range 0x61 0x7a\n"
        "  commit __L%u\n"
        "__MACRO%u_2:\n"
        "  range 0x30 0x39\n"
        "__L%u:\n"
        , label
        , label
        , label
        , label
        , label
        , label
        , label
      );
    } else if (0 == strcmp((char*)(node->vec.data), "%n")) {
      vec_printf(state->assembly,
        "  range 0x30 0x39\n"
      );
    } else if (0 == strcmp((char*)(node->vec.data), "%p")) {
      vec_printf(state->assembly,
        "  catch __MACRO%u_1\n"
        "  range 0x20 0x7e\n"
        "  commit __L%u\n"
        "__MACRO%u_1:\n"
        "  catch __MACRO%u_2\n"
        "  char 0x0a\n"
        "  commit __L%u\n"
        "__MACRO%u_2:\n"
        "  char 0x0c\n"
        "__L%u:\n"
        , label
        , label
        , label
        , label
        , label
        , label
        , label
      );
    } else if (0 == strcmp((char*)(node->vec.data), "%n")) {
      vec_printf(state->assembly,
        "  range 0x30 0x39\n"
      );
    } else {
      if (state->error) {
        vec_printf(state->error,
          "Error in macro; unknown macro.\n"
        );
      }
      RETURN_ERR(GPEGC_ERR_MACRO);
    }
  }
  return 0;
}

static
int gpeg_compile_capture
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      unsigned capture;
      memcpy(&capture, node->aux, sizeof(capture));
      if (capture == 0) {
        capture = ++(state->capture);
        memcpy(node->aux, &capture, sizeof(capture));
      }
      vec_append(vec, &capture, sizeof(capture));
      vec_printf(state->assembly,
        "  opencapture %u\n"
        , capture
      );
      if (state->slotmap) {
        fprintf(state->slotmap,
          "#define SLOT_%s_%u %u\n"
          , state->rulename
          , (state->rulecapture)++
          , capture
        );
        if (!(state->flags & GPEGC_FLG_AUTOCAPTURE)
            && state->rulecapture == 1)
        {
          fprintf(state->slotmap,
            "#define SLOT_%s SLOT_%s_0\n"
            , state->rulename
            , state->rulename
          );
        }
      }
    }
    break;
  case GPEG_FNC_POSTNODE:
    {
      unsigned* capture = (unsigned*)(vec->data);
      vec_printf(state->assembly,
        "  closecapture %u\n"
        , *capture
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_varcapture
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      char* variablename = (char*)(node->children.list[ 2 ]->vec.data);
      unsigned capture;
      memcpy(&capture, node->aux, sizeof(capture));
      if (capture == 0) {
        capture = ++(state->capture);
        memcpy(node->aux, &capture, sizeof(capture));
      }
      if (str2int_map_get(&(state->variables), variablename, &capture) != 0) {
        str2int_map_put(&(state->variables), variablename, capture);
      }
      vec_append(vec, &capture, sizeof(capture));
      vec_printf(state->assembly,
        "  opencapture %u\n"
        , capture
      );
      if (state->slotmap) {
        fprintf(state->slotmap,
          "#define SLOT_%s_%u %u\n"
          , state->rulename
          , (state->rulecapture)++
          , capture
        );
      }
    }
    break;
  case GPEG_FNC_POSTNODE:
    {
      unsigned* capture = (unsigned*)(vec->data);
      vec_printf(state->assembly,
        "  closecapture %u\n"
        , *capture
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_varref
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      char* variablename = (char*)(node->children.list[ 0 ]->vec.data);
      unsigned capture = 0;
      if (strcmp(variablename, "_")) {
        if (str2int_map_get(&(state->variables), variablename, &capture)) {
          if (state->error) {
            vec_printf(state->error,
              "Error in variable reference; unknown identifier '%s'.\n"
              , variablename
            );
          }
          RETURN_ERR(GPEGC_ERR_VARIABLE);
        }
      }
      vec_printf(state->assembly,
        "  var %u\n"
        , capture
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_hex
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      vec_printf(state->assembly,
        "  char 0x%s\n"
        , (char*)(&(node->vec.data[ 2 ]))
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_annotation
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    if (state->flags & GPEGC_FLG_ANNOTATE) {
      switch (node->children.count) {
      case 1:
        vec_printf(state->assembly,
          "@@%s\n"
          , (char*)(node->children.list[ 0 ]->vec.data)
        );
        break;
      case 2:
        vec_printf(state->assembly,
          "@@%s %s\n"
          , (char*)(node->children.list[ 0 ]->vec.data)
          , (char*)(node->children.list[ 1 ]->vec.data)
        );
        break;
      }
    }
  }
  return 0;
}

static
int gpeg_compile_endforce
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)i;
  (void)vec;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      vec_printf(state->assembly,
        "  end %s\n"
        , (char*)(node->children.list[ 0 ]->vec.data)
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_bitmask
  (gpege_node_t* node, unsigned phase, unsigned _i, vec_t* vec, void* arg)
{
  struct compilestate* state = arg;
  (void)node;
  (void)_i;
  (void)vec;

  switch (phase) {
  case GPEG_FNC_PRENODE:
    {
      uint8_t target = 0, mask = 0;
      for (unsigned i=0; i < 8 && i < node->vec.size-2; i++) {
        switch (node->vec.data[ i+1 ]) {
        case '0':
          mask |= (1<<(7-i));
          break;
        case '1':
          target |= (1<<(7-i));
          mask |= (1<<(7-i));
          break;
        case '_':
          break;
        }
      }
      vec_printf(state->assembly,
        "  bitmask false %u %.2x %.2x %.2x\n"
        , node->vec.size-2
        , target
        , target
        , mask
      );
    }
    break;
  }
  return 0;
}

static
int gpeg_compile_lim
  (gpege_node_t* node, unsigned phase, unsigned i, vec_t* vec, void* arg)
{
  if (phase == GPEG_FNC_PRENODE) {
    struct compilestate* state = arg;
    char* variablename = (char*)(node->children.list[ 0 ]->vec.data);
    unsigned endian = atoi((char*)(node->children.list[ 2 ]->vec.data));
    unsigned bitlength = atoi((char*)(node->children.list[ 4 ]->vec.data));
    char* function = (char*)(node->children.list[ 6 ]->vec.data);
    unsigned capture = 0;

    (void)node;
    (void)i;
    (void)vec;

    if (bitlength > 32) {
      if (state->error) {
        vec_printf(state->error,
          "Error in limit; bitlength > 32.\n"
        );
      }
      RETURN_ERR(GPEGC_ERR_BITLENGTH);
    }
    if (strcmp(variablename, "_")) {
      if (str2int_map_get(&(state->variables), variablename, &capture)) {
        if (state->error) {
          vec_printf(state->error,
            "Error in limit; variable reference '%s' not found.\n"
            , variablename
          );
        }
        RETURN_ERR(GPEGC_ERR_VARIABLE);
      }
    }
    vec_printf(state->assembly,
      "  limit %u %u %u\n"
      "  call %s\n"
      , (endian ? 1 : 0)
      , bitlength
      , capture
      , function
    );
  }
  return 0;
}

/**
 *
 */
int gpeg_compile
  (
    const vec_t* grammar,
    vec_t* assembly,
    unsigned flags,
    FILE* slotmap,
    vec_t* error
  )
{
  DEBUGFUNCTION
  ASSERT(grammar)
  ASSERT(assembly)

  vec_t bytecode = { (unsigned char*)grammar_byc, grammar_byc_len };
  gpege_result_t result = { 0 };
  struct compilestate state = {
    .flags = flags,
    .label = 1,
    .prefixset  = 0,
    .capture = 0,
    .input = grammar,
    .assembly = assembly,
    .error = error,
    .slotmap = slotmap,
  };
  int e = 0;

  if ((e = gpeg_engine_run(&bytecode, grammar, 0, &result)) != 0) {
    if (error) {
      char* errs[] = GPEGE_ERR_STRINGS;
      vec_printf(error,
        "Compiler parser engine ended in error; %s.\n", errs[ e ]
      );
    }
    RETURN_ERR(GPEGC_ERR_PARSER);
  } else if (!(result.success)) {
    if (error) {
      unsigned yx[ 2 ] = { 0 };
      e = strxypos((char*)(grammar->data), result.maxinputptr, yx);
      vec_printf(error,
        "Compiler parser engine ended in no match;\n"
        "Furthest input position reached: %u, which is line %u, character %u.\n"
        , result.maxinputptr
        , yx[ 0 ]
        , yx[ 1 ]
      );
    }
    RETURN_ERR(GPEGC_ERR_PARSER);
  }

  gpeg_result_remove_slot(&result, SLOT_S);
  gpeg_result_remove_slot(&result, SLOT_MULTILINECOMMENT);
  gpeg_result_remove_slot(&result, SLOT_COMMENT);

  gpege_node_t* tree = gpeg_result_to_tree(&result);
  gpeg_node_callback(tree, SLOT_RULE, gpeg_compile_rule, &state);
  gpeg_node_callback(tree, SLOT_EXPRESSION, gpeg_compile_expr, &state);
  gpeg_node_callback(tree, SLOT_REFERENCE, gpeg_compile_call, &state);
  gpeg_node_callback(tree, SLOT_ANY, gpeg_compile_any, &state);
  gpeg_node_callback(tree, SLOT_STRING, gpeg_compile_string, &state);
  gpeg_node_callback(tree, SLOT_QUANTIFIEDMATCHER, gpeg_compile_q, &state);
  gpeg_node_callback(tree, SLOT_SCANMATCHER, gpeg_compile_notand, &state);
  gpeg_node_callback(tree, SLOT_SET, gpeg_compile_set, &state);
  gpeg_node_callback(tree, SLOT_MACRO, gpeg_compile_macro, &state);
  gpeg_node_callback(tree, SLOT_CAPTURE, gpeg_compile_capture, &state);
  gpeg_node_callback(tree, SLOT_VARCAPTURE, gpeg_compile_varcapture, &state);
  gpeg_node_callback(tree, SLOT_VARREFERENCE, gpeg_compile_varref, &state);
  gpeg_node_callback(tree, SLOT_HEXLITERAL, gpeg_compile_hex, &state);
  gpeg_node_callback(tree, SLOT_ENDFORCE, gpeg_compile_endforce, &state);
  gpeg_node_callback(tree, SLOT_ANNOTATION, gpeg_compile_annotation, &state);
  gpeg_node_callback(tree, SLOT_BITMASK, gpeg_compile_bitmask, &state);
  gpeg_node_callback(tree, SLOT_LIMITEDCALL, gpeg_compile_lim, &state);

  vec_printf(assembly,
    "-- GPEG compiler, release %-.*s\n"
    "call __main\n"
    "end 0\n"
    "\n"
    , release_len
    , release
  );

  CHECK(gpeg_node_run(tree));

  RETURN_OK;
}
