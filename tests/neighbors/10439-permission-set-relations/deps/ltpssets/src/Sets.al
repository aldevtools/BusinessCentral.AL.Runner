// The sets other apps extend: BASE0 by no app, BASE1 and BASE2 by the main app, DUPB by the main app with a name the set
// itself includes, DUP2 by the main app and the third app (deps/thirdext) with one name, DUPX with an exclude the main app
// then includes. None of BASE0, BASE1, BASE2, DUPB, DUP2 and DUPX has an extension of its own app: the probe measured two
// extensions of two other apps, not a base app's extension beside another app's (corpus PR 2029, review of PR 10443 HIGH 8).
permissionset 54310 "NBX BASE0" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54311 "NBX BASE1" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54312 "NBX BASE2" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54313 "NBX LEAF" { Assignable = true; }
permissionset 54314 "NBX ADD1" { Assignable = true; }
permissionset 54315 "NBX ADD2" { Assignable = true; }
permissionset 54316 "NBX DUPB" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54317 "NBX DUP2" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54318 "NBX DUPX" { Assignable = true; ExcludedPermissionSets = "NBX ADD1"; }
// A base set that excludes ADD1 and a same-app extension that includes it: the two declarations share the direct table's
// key, and main lists the include first, so the direct read keeps Include (review of PR 10443, HIGH 3).
permissionset 54322 "NBX DCOL" { Assignable = true; ExcludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54323 "NBX EXT SAME DCOL" extends "NBX DCOL" { IncludedPermissionSets = "NBX ADD1"; }
