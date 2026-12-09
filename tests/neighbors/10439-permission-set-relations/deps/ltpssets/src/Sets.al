// The sets the main app's extensions extend: BASE0 by no app, BASE1 and BASE2 by the main app, DUPB by the main app with a
// name the set itself includes, DUP2 by the set's own app and the main app with one name, DUPX with an exclude the main app
// then includes. The same-app extension of BASE2 and DUP2 sits here, the other-app ones in the main app.
permissionset 54310 "NBX BASE0" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54311 "NBX BASE1" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54312 "NBX BASE2" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54313 "NBX LEAF" { Assignable = true; }
permissionset 54314 "NBX ADD1" { Assignable = true; }
permissionset 54315 "NBX ADD2" { Assignable = true; }
permissionset 54316 "NBX DUPB" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54317 "NBX DUP2" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54318 "NBX DUPX" { Assignable = true; ExcludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54319 "NBX EXT SAME BASE2" extends "NBX BASE2" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54320 "NBX EXT SAME DUP2" extends "NBX DUP2" { IncludedPermissionSets = "NBX ADD1"; }
