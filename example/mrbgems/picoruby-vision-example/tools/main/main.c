#include "picoruby.h"
#include <stdint.h>

#ifndef HEAP_SIZE
#define HEAP_SIZE (1024 * 6400 - 1)
#endif
static uint8_t vm_heap[HEAP_SIZE];

mrb_state *global_mrb = NULL;

int
main(int argc, char **argv)
{
  mrb_state *vm = NULL;
  picorb_vm_init();
  return 0;
}
