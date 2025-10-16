extends RigidBody3D

func _ready():
	# Configuration
	mass = 1.0
	gravity_scale = 1.0
	
	# Physics Material pour le rebond
	var physics_mat = PhysicsMaterial.new()
	physics_mat.bounce = 0.7  # Bon rebond pour un ballon
	physics_material_override = physics_mat
