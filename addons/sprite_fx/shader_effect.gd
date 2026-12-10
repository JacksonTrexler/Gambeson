class_name SpriteFXShader
extends SpriteFXEffect

# Runs a shader on the target, tweening its `progress` uniform from 0 to 1 over the duration. The target's own material is
# replaced (revert: true puts it back). Besides `progress`, the shader may declare `rect_pos` and `rect_size`
# (the sprite's local rect, filled in here) and take anything in `params`. See shaders/*.gdshader for the pattern.

@export var shader: Shader
@export var params: Dictionary[String, Variant] = {}  # the shader's other uniforms
@export var progress_param := "progress"
@export var trans := Tween.TRANS_LINEAR
@export var easing := Tween.EASE_IN_OUT


func _run(target: CanvasItem) -> Tween:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k in params:
		mat.set_shader_parameter(k, params[k])
	var r := extent(target)
	mat.set_shader_parameter("rect_pos", r.position)
	mat.set_shader_parameter("rect_size", r.size)
	mat.set_shader_parameter(progress_param, 0.0)
	target.material = mat
	var tw := target.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter(progress_param, v), 0.0, 1.0, duration).set_trans(trans).set_ease(easing)
	return tw
