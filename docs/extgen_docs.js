/**
 * @function_partial fracture_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial fracture_is_ready
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial fracture_last_error_code
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial fracture_get_model_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_shutdown
 * @function_end
 */

/**
 * @function_partial fracture_model_exists
 * @param {Real} model
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial fracture_model_destroy
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_copy
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_get_info
 * @param {Real} model
 * @returns {Struct.FractureInfo}
 * @function_end
 */

/**
 * @function_partial fracture_model_transform
 * @param {Real} model
 * @param {Array[Real]} matrix
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_set_inside
 * @param {Real} model
 * @param {Real} colour
 * @param {Real} texture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_contains
 * @param {Real} model
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial fracture_model_slice
 * @param {Real} model
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @param {Real} nx
 * @param {Real} ny
 * @param {Real} nz
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial fracture_model_separate
 * @param {Real} model
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial fracture_model_get_neighbours
 * @param {Real} model
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial fracture_model_get_size
 * @param {Real} model
 * @param {Real} part
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_write
 * @param {Real} model
 * @param {Real} part
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @param {Buffer} destination
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial fracture_model_write_hull
 * @param {Real} model
 * @param {Real} most
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @param {Buffer} destination
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __fracture_model_create
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} count
 * @param {Array[Real]} layout
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __fracture_model_break
 * @param {Real} model
 * @param {Array[Real]} options
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __fracture_model_break_async
 * @param {Real} model
 * @param {Array[Real]} options
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __fracture_job_take
 * @param {Real} job
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __fracture_hold_file
 * @param {Array[Real]} models
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __fracture_held_read
 * @param {Buffer} destination
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __fracture_read_file
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @struct_partial FractureInfo
 * @member {Real} triangles
 * @member {Real} inside
 * @member {Real} volume
 * @member {Real} area
 * @member {Real} area_inside
 * @member {Bool} closed
 * @member {Array[Real]} center
 * @member {Array[Real]} bounds
 * @struct_end
 */

/**
 * @enum_partial FractureError
 * @member Ok
 * @member InvalidHandle
 * @member InvalidArgument
 * @member OutOfMemory
 * @member BufferTooSmall
 * @member InvalidData
 * @enum_end
 */

/**
 * @enum_partial FracturePattern
 * @member Even
 * @member Impact
 * @member Glass
 * @member Bricks
 * @enum_end
 */

/**
 * @enum_partial FracturePart
 * @member All
 * @member Outside
 * @member Inside
 * @enum_end
 */

