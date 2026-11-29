#if defined(PICORB_VM_MRUBY)

#include "mruby.h"
#include "mruby/presym.h"
#include "mruby/string.h"
#include "mruby/array.h"
#include "mruby/error.h"
#include "mruby/class.h"
#include <stdint.h>
#include <stdlib.h>

int32_t pv_recognize_text(const char *path, char **out);
int32_t pv_detect_faces(const char *path, char **out);
void pv_camera_start(int32_t front, int64_t interval_ms, int64_t text_interval_ms);
void pv_camera_stop(void);
int64_t pv_camera_snapshot(char **state, char **faces, char **text);

static mrb_value
take_string(mrb_state *mrb, char *s)
{
  mrb_value v = mrb_str_new_cstr(mrb, s);
  free(s);
  return v;
}

static mrb_value
analyze_file(mrb_state *mrb, int32_t (*fn)(const char *, char **))
{
  const char *path;
  mrb_get_args(mrb, "z", &path);
  char *out = NULL;
  int32_t status = fn(path, &out);
  mrb_value result = take_string(mrb, out);
  if (status == 1) mrb_exc_raise(mrb, mrb_exc_new_str(mrb, E_ARGUMENT_ERROR, result));
  if (status != 0) {
    struct RClass *error = mrb_class_get_under_id(mrb, mrb_module_get_id(mrb, MRB_SYM(Vision)), MRB_SYM(Error));
    mrb_exc_raise(mrb, mrb_exc_new_str(mrb, error, result));
  }
  return result;
}

static mrb_value
mrb_vision_s_recognize_text(mrb_state *mrb, mrb_value self)
{
  return analyze_file(mrb, pv_recognize_text);
}

static mrb_value
mrb_vision_s_detect_faces(mrb_state *mrb, mrb_value self)
{
  return analyze_file(mrb, pv_detect_faces);
}

static mrb_value
mrb_camera_s_start(mrb_state *mrb, mrb_value self)
{
  mrb_bool front;
  mrb_int interval_ms, text_interval_ms;
  mrb_get_args(mrb, "bii", &front, &interval_ms, &text_interval_ms);
  pv_camera_start(front ? 1 : 0, (int64_t)interval_ms, (int64_t)text_interval_ms);
  return mrb_nil_value();
}

static mrb_value
mrb_camera_s_stop(mrb_state *mrb, mrb_value self)
{
  pv_camera_stop();
  return mrb_nil_value();
}

static mrb_value
mrb_camera_s_snapshot(mrb_state *mrb, mrb_value self)
{
  char *state = NULL, *faces = NULL, *text = NULL;
  int64_t seq = pv_camera_snapshot(&state, &faces, &text);
  mrb_value values[4] = {
    take_string(mrb, state),
    take_string(mrb, faces),
    take_string(mrb, text),
    mrb_int_value(mrb, (mrb_int)seq),
  };
  return mrb_ary_new_from_values(mrb, 4, values);
}

void
mrb_picoruby_vision_gem_init(mrb_state *mrb)
{
  struct RClass *vision = mrb_define_module_id(mrb, MRB_SYM(Vision));
  mrb_define_class_method_id(mrb, vision, MRB_SYM(_recognize_text), mrb_vision_s_recognize_text, MRB_ARGS_REQ(1));
  mrb_define_class_method_id(mrb, vision, MRB_SYM(_detect_faces), mrb_vision_s_detect_faces, MRB_ARGS_REQ(1));

  struct RClass *camera = mrb_define_module_under_id(mrb, vision, MRB_SYM(Camera));
  mrb_define_class_method_id(mrb, camera, MRB_SYM(_start), mrb_camera_s_start, MRB_ARGS_REQ(3));
  mrb_define_class_method_id(mrb, camera, MRB_SYM(_stop), mrb_camera_s_stop, MRB_ARGS_NONE());
  mrb_define_class_method_id(mrb, camera, MRB_SYM(_snapshot), mrb_camera_s_snapshot, MRB_ARGS_NONE());
}

void
mrb_picoruby_vision_gem_final(mrb_state *mrb)
{
}

#else
#error "picoruby-vision targets the full mruby VM (MicroRuby) only; mruby/c (femtoruby) is not supported."
#endif
