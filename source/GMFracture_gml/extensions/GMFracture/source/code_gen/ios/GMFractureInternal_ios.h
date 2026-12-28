// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMFractureInternal : NSObject
- (char*)__EXT_NATIVE__fracture_get_version;
- (double)__EXT_NATIVE__fracture_is_ready;
- (double)__EXT_NATIVE__fracture_last_error_code;
- (char*)__EXT_NATIVE__fracture_last_error;
- (double)__EXT_NATIVE__fracture_get_model_count;
- (double)__EXT_NATIVE__fracture_shutdown;
- (double)__EXT_NATIVE__fracture_model_exists:(double)model;
- (double)__EXT_NATIVE__fracture_model_destroy:(double)model;
- (double)__EXT_NATIVE__fracture_model_copy:(double)model;
- (double)__EXT_NATIVE__fracture_model_get_info:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__fracture_model_transform:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__fracture_model_set_inside:(double)model arg1:(double)colour arg2:(double)texture;
- (double)__EXT_NATIVE__fracture_model_contains:(double)model arg1:(double)x arg2:(double)y arg3:(double)z;
- (double)__EXT_NATIVE__fracture_model_slice:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__fracture_model_separate:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__fracture_model_get_neighbours:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__fracture_model_get_size:(double)model arg1:(double)part;
- (double)__EXT_NATIVE__fracture_model_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__fracture_model_write_hull:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____fracture_model_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____fracture_model_break:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____fracture_model_break_async:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____fracture_job_take:(double)job arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____fracture_hold_file:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____fracture_held_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____fracture_read_file:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__GMFracture_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__GMFracture_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end

