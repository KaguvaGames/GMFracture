// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMFracture_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMFracture_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__fracture_get_version();
GMEXPORT double __EXT_NATIVE__fracture_is_ready();
GMEXPORT double __EXT_NATIVE__fracture_last_error_code();
GMEXPORT char* __EXT_NATIVE__fracture_last_error();
GMEXPORT double __EXT_NATIVE__fracture_get_model_count();
GMEXPORT double __EXT_NATIVE__fracture_shutdown();
GMEXPORT double __EXT_NATIVE__fracture_model_exists(double model);
GMEXPORT double __EXT_NATIVE__fracture_model_destroy(double model);
GMEXPORT double __EXT_NATIVE__fracture_model_copy(double model);
GMEXPORT double __EXT_NATIVE__fracture_model_get_info(double model, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_transform(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_set_inside(double model, double colour, double texture);
GMEXPORT double __EXT_NATIVE__fracture_model_contains(double model, double x, double y, double z);
GMEXPORT double __EXT_NATIVE__fracture_model_slice(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_separate(double model, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_get_neighbours(double model, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_get_size(double model, double part);
GMEXPORT double __EXT_NATIVE__fracture_model_write(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__fracture_model_write_hull(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_model_create(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_model_break(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_model_break_async(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_job_take(double job, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_hold_file(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_held_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____fracture_read_file(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);

