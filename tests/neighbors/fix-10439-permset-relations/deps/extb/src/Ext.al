permissionsetextension 54430 "NB39X EXT B2" extends "NB39X X2"
{
    IncludedPermissionSets = "NB39X ADD2";
}

permissionset 54431 "NB39X TWIN" { Assignable = true; }

permissionset 54432 "NB39X USESTWIN"
{
    Assignable = true;
    IncludedPermissionSets = "NB39X TWIN";
}

permissionsetextension 54433 "NB39X EXT B3" extends "NB39X DUPB" { IncludedPermissionSets = "NB39X LEAF"; }
permissionsetextension 54434 "NB39X EXT B4" extends "NB39X DUP2" { IncludedPermissionSets = "NB39X ADD1"; }
permissionsetextension 54435 "NB39X EXT B5" extends "NB39X DUPX" { IncludedPermissionSets = "NB39X ADD1"; }
