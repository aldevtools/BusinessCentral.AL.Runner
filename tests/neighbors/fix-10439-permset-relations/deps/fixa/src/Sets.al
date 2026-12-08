// X0 has no extension; X1 is extended by the main app; X2 by the main app and by app NB39 Extension App. Both extend with includes only.
permissionset 54420 "NB39X LEAF" { Assignable = true; }
permissionset 54421 "NB39X ADD1" { Assignable = true; }
permissionset 54422 "NB39X ADD2" { Assignable = true; }
permissionset 54423 "NB39X X0" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54424 "NB39X X1" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54425 "NB39X X2" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }

// Two sets of one name in two apps: a set that names it has no single target (its relations are not served).
permissionset 54426 "NB39X TWIN" { Assignable = true; }
