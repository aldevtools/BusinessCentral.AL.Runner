// Permission set extensions of the sets app's sets, declared here: another app than the set's own.
permissionsetextension 54401 "NBX EXT MAIN BASE1" extends "NBX BASE1" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54402 "NBX EXT MAIN BASE2" extends "NBX BASE2" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54403 "NBX EXT MAIN DUPB" extends "NBX DUPB" { IncludedPermissionSets = "NBX LEAF"; }
permissionsetextension 54404 "NBX EXT MAIN DUPX" extends "NBX DUPX" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54405 "NBX EXT MAIN DUP2" extends "NBX DUP2" { IncludedPermissionSets = "NBX ADD1"; }
// Extends the third app's "NBX IMPOSTOR" (54317), not the sets app's "NBX DUP2" of the same numeric id (review of PR
// 10443, HIGH 2).
permissionsetextension 54406 "NBX EXT MAIN IMPOSTOR" extends "NBX IMPOSTOR" { IncludedPermissionSets = "NBX ADD2"; }
