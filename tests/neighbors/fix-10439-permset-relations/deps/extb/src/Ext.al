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
