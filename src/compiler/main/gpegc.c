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
#include <gpeg/assembler/gpeg_assembler.h>
#include <gpeg/engine/release.h>
#include <andy/queryargs.h>
#include <andy/absorb_file.h>
#include <andy/vec_t.h>

static
char* usage =
  "%s release %-.*s\n"
  "Usage: %s [options]\n"
  "Where options are:\n"
  "-? or -h    Display this text and exit.\n"
  "\n"
  "-i <path>   Specify input path.\n"
  "-o <path>   Specify output path.\n"
  "-C          Treat every rule as an automatic capture region.\n"
  "-M <path>   Specify slotmap header file.\n"
  "-I          Integrate compilation with assembly (output is bytecode).\n"
  "-L <path>   Specify labelmap file (when integrated compiling).\n"
  "-a          Annotate the assembly.\n"
  "\n"
  "--opt-noctr Do not emit counter and condjump instructions.\n"
  "--opt_duplabel Allow duplicate labels.\n"
;

/**
 *
 */
int main
  (int argc, char* argv[])
{
  char defaultinput[] = "-";
  char defaultoutput[] = "-";
  char* inputfile = defaultinput;
  char* outputfile = defaultoutput;
  FILE* slotmap = NULL;
  FILE* labelmapfile = NULL;
  vec_t labelmap = { 0 };
  char* value;
  vec_t input = { 0 };
  vec_t output = { 0 };
  vec_t error = { 0 };
  int fdout = 1;
  unsigned flags = 0;
  int integrated = 0;
  unsigned aflags = 0;

#ifdef _DEBUG
  fprintf(stderr, "gpegc DEBUG version, release %-.*s\n", release_len, release);
#endif

  if (queryargs(argc, argv, '?', "help", 0, 0, 0, 0) == 0
      || queryargs(argc, argv, 'h', "help", 0, 0, 0, 0) == 0)
  {
    printf(usage, argv[ 0 ], release_len, release, argv[ 0 ]);
    exit(0);
  }
  if (queryargs(argc, argv, 'i', "input", 0, 1, 0, &value) == 0) {
    inputfile = value;
  }
  if (queryargs(argc, argv, 'o', "output", 0, 1, 0, &value) == 0) {
    outputfile = value;
  }
  if (queryargs(argc, argv, 'C', "autocapture", 0, 0, 0, 0) == 0) {
    flags |= GPEGC_FLG_AUTOCAPTURE;
  }
  if (queryargs(argc, argv, 0, "opt-noctr", 0, 0, 0, 0) == 0) {
    flags |= GPEGC_FLG_NOCOUNTER;
  }
  if (queryargs(argc, argv, 0, "opt-duplabel", 0, 0, 0, 0) == 0) {
    aflags |= GPEGA_FLG_DUPLICATELABELS;
  }
  if (queryargs(argc, argv, 'a', "annotate", 0, 0, 0, 0) == 0) {
    flags |= GPEGC_FLG_ANNOTATE;
  }
  if (queryargs(argc, argv, 'M', "slotmap", 0, 1, 0, &value) == 0) {
    if ((slotmap = fopen(value, "w")) == NULL) {
      fprintf(stderr, "Could not open slotmap file '%s'.\n", value);
      return ~0;
    }
  }
  if (queryargs(argc, argv, 'I', "integrated", 0, 0, 0, 0) == 0) {
    integrated = 1;
  }
  if (queryargs(argc, argv, 'L', "labelmap", 0, 1, 0, &value) == 0) {
    if (integrated) {
      if ((labelmapfile = fopen(value, "w")) == NULL) {
        fprintf(stderr, "Could not open labelmap file '%s'.\n", value);
        return ~0;
      }
    } else {
      fprintf(stderr, "Labelmap requires integrated compilation (-I).\n");
      return ~0;
    }
  }
  if (absorb_file(inputfile, &(input.data), &(input.size))) {
    fprintf(stderr, "Could not absorb file '%s'\n", inputfile);
    return ~0;
  }

  if (integrated) {
    vec_t assembly = { 0 };
    if (gpeg_compile(&input, &assembly, flags, slotmap, &error)) {
      fprintf(stderr, "Compilation error.\n");
      if (error.data) {
        fprintf(stderr, "%s", error.data);
        free(error.data);
      }
      return ~0;
    }
    if (gpeg_assemble(&assembly, &output, aflags, &error, labelmapfile ? &labelmap : NULL)) {
      fprintf(stderr, "Assmbly error.\n");
      if (error.data) {
        fprintf(stderr, "%s", error.data);
        free(error.data);
      }
      return ~0;
    }
    if (error.data) {
      fprintf(stderr, "There were warnings:\n%s", error.data);
      free(error.data);
    }
    if (labelmapfile) {
      fwrite(labelmap.data, 1, labelmap.size, labelmapfile);
      fclose(labelmapfile);
    }
  } else {
    if (gpeg_compile(&input, &output, flags, slotmap, &error)) {
      fprintf(stderr, "Compilation error.\n");
      if (error.data) {
        fprintf(stderr, "%s", error.data);
        free(error.data);
      }
      return ~0;
    } else if (error.data) {
      fprintf(stderr, "There were warnings:\n%s", error.data);
      free(error.data);
    }
  }
  if (0 != strcmp(outputfile, "-")) {
    fdout = open(outputfile, O_WRONLY|O_CREAT|O_TRUNC, 0644);
    if (fdout == -1) {
      fprintf(stderr, "Compiler: could not open output file '%s'.\n", outputfile);
      return ~0;
    }
  }
  if (write_insistent(fdout, output.data, output.size, 0)) {
    fprintf(stderr, "Compiler: output writing error: %d\n", errno);
    return ~0;
  }
  close(fdout);
  if (slotmap) {
    fclose(slotmap);
  }

  return 0;
}
