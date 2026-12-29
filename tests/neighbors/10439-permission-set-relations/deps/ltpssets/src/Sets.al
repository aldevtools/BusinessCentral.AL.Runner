// The sets other apps extend: BASE0 by no app, BASE1 and BASE2 by the main app, DUPB by the main app with a name the set
// itself includes, DUP2 by the main app and the third app (deps/thirdext) with one name, DUPX with an exclude the main app
// then includes. The measured extension shapes are none, one and two of two other apps (corpus PR 2029, review of PR 10443
// HIGH 5); the layout matrix below probes the others.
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

// Extension layout matrix (review of PR 10443, HIGH 5): zero, one, two and many extensions across one, two and many
// apps, with distinct and duplicate includes and own-app and other-app extensions.
permissionset 54319 "NBX ADD3" { Assignable = true; }
permissionset 54320 "NBX TWOONE" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54321 "NBX TWOOWN" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54324 "NBX THREE" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54325 "NBX MANY" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54326 "NBX MIX" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionset 54327 "NBX OWN1" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
permissionsetextension 54340 "NBX EXT SAME OWN1" extends "NBX OWN1" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54341 "NBX EXT SAME TWOOWN A" extends "NBX TWOOWN" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54342 "NBX EXT SAME TWOOWN B" extends "NBX TWOOWN" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54343 "NBX EXT SAME MIX" extends "NBX MIX" { IncludedPermissionSets = "NBX ADD1"; }
