extends RigidBody3D

func _ready():
	# Je règle la masse pour que le ballon ne soit pas trop léger
	mass = 0.5 
	gravity_scale = 1.0
	
	# Je crée un matériau physique pour que ça rebondisse bien
	var physics_mat = PhysicsMaterial.new()
	physics_mat.bounce = 0.7
	physics_material_override = physics_mat
