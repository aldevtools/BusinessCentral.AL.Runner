// Extensions of the sets app's sets, declared in a third app (neither the set's own app nor the main test app): the shape
// the probe measured is two extensions of two other apps (corpus PR 2029, review of PR 10443 HIGH 8). BASE2 gets ADD2 here
// and ADD1 from the main app; DUP2 gets ADD1 here and from the main app, one item after the merge.
permissionsetextension 54330 "NBX EXT THIRD BASE2" extends "NBX BASE2" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54331 "NBX EXT THIRD DUP2" extends "NBX DUP2" { IncludedPermissionSets = "NBX ADD1"; }
// A set at the same numeric ID as the sets app's "NBX DUP2" (54317), under a different name. An extension in the main app
// extends it: matched by id alone it would merge into "NBX DUP2" too, which this app never touches (review of PR 10443,
// HIGH 2). The resolved base object (id and app) keeps them apart.
permissionset 54317 "NBX IMPOSTOR" { Assignable = true; IncludedPermissionSets = "NBX LEAF"; }
