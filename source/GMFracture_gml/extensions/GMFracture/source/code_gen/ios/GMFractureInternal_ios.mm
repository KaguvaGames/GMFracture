// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMFractureInternal_ios.h"
#import "native/GMFractureInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMFractureInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMFractureInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE__fracture_get_version
{
    return __EXT_NATIVE__fracture_get_version();
}
- (double)__EXT_NATIVE__fracture_is_ready
{
    return __EXT_NATIVE__fracture_is_ready();
}
- (double)__EXT_NATIVE__fracture_last_error_code
{
    return __EXT_NATIVE__fracture_last_error_code();
}
- (char*)__EXT_NATIVE__fracture_last_error
{
    return __EXT_NATIVE__fracture_last_error();
}
- (double)__EXT_NATIVE__fracture_get_model_count
{
    return __EXT_NATIVE__fracture_get_model_count();
}
- (double)__EXT_NATIVE__fracture_shutdown
{
    return __EXT_NATIVE__fracture_shutdown();
}
- (double)__EXT_NATIVE__fracture_model_exists:(double)model
{
    return __EXT_NATIVE__fracture_model_exists(model);
}
- (double)__EXT_NATIVE__fracture_model_destroy:(double)model
{
    return __EXT_NATIVE__fracture_model_destroy(model);
}
- (double)__EXT_NATIVE__fracture_model_copy:(double)model
{
    return __EXT_NATIVE__fracture_model_copy(model);
}
- (double)__EXT_NATIVE__fracture_model_get_info:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__fracture_model_get_info(model, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_transform:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__fracture_model_transform(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_set_inside:(double)model arg1:(double)colour arg2:(double)texture
{
    return __EXT_NATIVE__fracture_model_set_inside(model, colour, texture);
}
- (double)__EXT_NATIVE__fracture_model_contains:(double)model arg1:(double)x arg2:(double)y arg3:(double)z
{
    return __EXT_NATIVE__fracture_model_contains(model, x, y, z);
}
- (double)__EXT_NATIVE__fracture_model_slice:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE__fracture_model_slice(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_separate:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__fracture_model_separate(model, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_get_neighbours:(double)model arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__fracture_model_get_neighbours(model, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_get_size:(double)model arg1:(double)part
{
    return __EXT_NATIVE__fracture_model_get_size(model, part);
}
- (double)__EXT_NATIVE__fracture_model_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__fracture_model_write(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__fracture_model_write_hull:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__fracture_model_write_hull(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____fracture_model_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____fracture_model_create(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____fracture_model_break:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE____fracture_model_break(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____fracture_model_break_async:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____fracture_model_break_async(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____fracture_job_take:(double)job arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE____fracture_job_take(job, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____fracture_hold_file:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____fracture_hold_file(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____fracture_held_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____fracture_held_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____fracture_read_file:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE____fracture_read_file(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__GMFracture_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMFracture_invocation_handler(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMFracture_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMFracture_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

