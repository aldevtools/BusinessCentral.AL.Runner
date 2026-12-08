// X0 has no extension; X1 is extended by the main app; X2 by the main app and by app NB39 Extension App. Both extend with includes only.
permissionset 54420 "NB39X LEAF" { Assignable = true; }
permissionset 54421 "NB39X ADD1" { Assignable = true; }
permissionset 54422 "NB39X ADD2" { Assignable = true; }
permissionset 54423 "NB39X X0" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54424 "NB39X X1" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54425 "NB39X X2" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }

// Two sets of one name in two apps: a set that names it has no single target (its relations are not served).
permissionset 54426 "NB39X TWIN" { Assignable = true; }

// Includes that an extension names again: DUPB includes LEAF (EXT B3 names LEAF again), DUP2 includes LEAF (EXT B4 and the main app's extension
// both include ADD1), DUPX excludes ADD1 (EXT B5 includes ADD1).
permissionset 54427 "NB39X DUPB" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54428 "NB39X DUP2" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }
permissionset 54429 "NB39X DUPX" { Assignable = true; ExcludedPermissionSets = "NB39X ADD1"; }
