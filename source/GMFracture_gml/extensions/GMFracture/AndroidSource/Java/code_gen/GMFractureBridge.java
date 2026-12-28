package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMFractureBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMFracture");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMFracture_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMFracture_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__fracture_get_version();
    public static native double __EXT_JNI__fracture_is_ready();
    public static native double __EXT_JNI__fracture_last_error_code();
    public static native String __EXT_JNI__fracture_last_error();
    public static native double __EXT_JNI__fracture_get_model_count();
    public static native double __EXT_JNI__fracture_shutdown();
    public static native double __EXT_JNI__fracture_model_exists(double model);
    public static native double __EXT_JNI__fracture_model_destroy(double model);
    public static native double __EXT_JNI__fracture_model_copy(double model);
    public static native double __EXT_JNI__fracture_model_get_info(double model, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__fracture_model_transform(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__fracture_model_set_inside(double model, double colour, double texture);
    public static native double __EXT_JNI__fracture_model_contains(double model, double x, double y, double z);
    public static native double __EXT_JNI__fracture_model_slice(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__fracture_model_separate(double model, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__fracture_model_get_neighbours(double model, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__fracture_model_get_size(double model, double part);
    public static native double __EXT_JNI__fracture_model_write(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__fracture_model_write_hull(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____fracture_model_create(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____fracture_model_break(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____fracture_model_break_async(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____fracture_job_take(double job, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____fracture_hold_file(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____fracture_held_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____fracture_read_file(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
}