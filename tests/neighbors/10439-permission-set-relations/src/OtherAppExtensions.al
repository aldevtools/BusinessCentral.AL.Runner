// Permission set extensions of the sets app's sets, declared here: another app than the set's own.
permissionsetextension 54401 "NBX EXT MAIN BASE1" extends "NBX BASE1" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54402 "NBX EXT MAIN BASE2" extends "NBX BASE2" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54403 "NBX EXT MAIN DUPB" extends "NBX DUPB" { IncludedPermissionSets = "NBX LEAF"; }
permissionsetextension 54404 "NBX EXT MAIN DUPX" extends "NBX DUPX" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54405 "NBX EXT MAIN DUP2" extends "NBX DUP2" { IncludedPermissionSets = "NBX ADD1"; }
// Extends the third app's "NBX IMPOSTOR" (54317), not the sets app's "NBX DUP2" of the same numeric id (review of PR
// 10443, HIGH 2).
permissionsetextension 54406 "NBX EXT MAIN IMPOSTOR" extends "NBX IMPOSTOR" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54444 "NBX EXT MAIN TWOONE A" extends "NBX TWOONE" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54445 "NBX EXT MAIN TWOONE B" extends "NBX TWOONE" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54446 "NBX EXT MAIN THREE" extends "NBX THREE" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54447 "NBX EXT MAIN MANY A" extends "NBX MANY" { IncludedPermissionSets = "NBX ADD1"; }
permissionsetextension 54448 "NBX EXT MAIN MANY B" extends "NBX MANY" { IncludedPermissionSets = "NBX ADD2"; }
permissionsetextension 54449 "NBX EXT MAIN MIX" extends "NBX MIX" { IncludedPermissionSets = "NBX ADD2"; }
