package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMFractureBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMFractureInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMFracture_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMFracture_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMFracture_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMFracture_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__fracture_get_version()
    {
        return __EXT_JNI__fracture_get_version();
    }
    public double __EXT_NATIVE__fracture_is_ready()
    {
        return __EXT_JNI__fracture_is_ready();
    }
    public double __EXT_NATIVE__fracture_last_error_code()
    {
        return __EXT_JNI__fracture_last_error_code();
    }
    public String __EXT_NATIVE__fracture_last_error()
    {
        return __EXT_JNI__fracture_last_error();
    }
    public double __EXT_NATIVE__fracture_get_model_count()
    {
        return __EXT_JNI__fracture_get_model_count();
    }
    public double __EXT_NATIVE__fracture_shutdown()
    {
        return __EXT_JNI__fracture_shutdown();
    }
    public double __EXT_NATIVE__fracture_model_exists(double model)
    {
        return __EXT_JNI__fracture_model_exists(model);
    }
    public double __EXT_NATIVE__fracture_model_destroy(double model)
    {
        return __EXT_JNI__fracture_model_destroy(model);
    }
    public double __EXT_NATIVE__fracture_model_copy(double model)
    {
        return __EXT_JNI__fracture_model_copy(model);
    }
    public double __EXT_NATIVE__fracture_model_get_info(double model, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__fracture_model_get_info(model, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_transform(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__fracture_model_transform(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_set_inside(double model, double colour, double texture)
    {
        return __EXT_JNI__fracture_model_set_inside(model, colour, texture);
    }
    public double __EXT_NATIVE__fracture_model_contains(double model, double x, double y, double z)
    {
        return __EXT_JNI__fracture_model_contains(model, x, y, z);
    }
    public double __EXT_NATIVE__fracture_model_slice(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__fracture_model_slice(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_separate(double model, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__fracture_model_separate(model, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_get_neighbours(double model, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__fracture_model_get_neighbours(model, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_get_size(double model, double part)
    {
        return __EXT_JNI__fracture_model_get_size(model, part);
    }
    public double __EXT_NATIVE__fracture_model_write(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__fracture_model_write(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__fracture_model_write_hull(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__fracture_model_write_hull(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____fracture_model_create(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____fracture_model_create(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____fracture_model_break(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____fracture_model_break(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____fracture_model_break_async(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____fracture_model_break_async(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____fracture_job_take(double job, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____fracture_job_take(job, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____fracture_hold_file(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____fracture_hold_file(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____fracture_held_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____fracture_held_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____fracture_read_file(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____fracture_read_file(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
}