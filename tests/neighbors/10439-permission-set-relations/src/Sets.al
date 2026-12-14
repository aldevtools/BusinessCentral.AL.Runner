dotnet
{
    assembly("Microsoft.Dynamics.Nav.NavUserAccount")
    {
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; NB10439Helper) { }
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; NB10439Relation) { }
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; NB10439Relations) { }
    }
}

// ROOT includes ZLEAF and MID (declared out of name order) and excludes EXCL; MID includes ALEAF; EXCL includes EXCLCHILD.
permissionset 54390 "NB39 ROOT"
{
    Assignable = true;
    IncludedPermissionSets = "NB39 ZLEAF", "NB39 MID";
    ExcludedPermissionSets = "NB39 EXCL";
}

permissionset 54391 "NB39 MID"
{
    Assignable = true;
    IncludedPermissionSets = "NB39 ALEAF";
}

permissionset 54392 "NB39 ALEAF"
{
    Assignable = true;
}

permissionset 54393 "NB39 ZLEAF"
{
    Assignable = true;
}

permissionset 54394 "NB39 EXCL"
{
    Assignable = true;
    IncludedPermissionSets = "NB39 EXCLCHILD";
}

permissionset 54395 "NB39 EXCLCHILD"
{
    Assignable = true;
}

// A chain of seven sets: L1 includes L2, ..., L6 includes L7. Depth 4 lists five relations (Indent 0 to 4), depth 5 six
// (Indent 0 to 5); the corpus measured depth 0 through 4, so the depth 5 and the -2147483648 cells are for it (review of
// PR 10443, HIGH 8).
permissionset 54396 "NB39 L1" { Assignable = true; IncludedPermissionSets = "NB39 L2"; }
permissionset 54397 "NB39 L2" { Assignable = true; IncludedPermissionSets = "NB39 L3"; }
permissionset 54398 "NB39 L3" { Assignable = true; IncludedPermissionSets = "NB39 L4"; }
permissionset 54399 "NB39 L4" { Assignable = true; IncludedPermissionSets = "NB39 L5"; }
permissionset 54407 "NB39 L5" { Assignable = true; IncludedPermissionSets = "NB39 L6"; }
permissionset 54408 "NB39 L6" { Assignable = true; IncludedPermissionSets = "NB39 L7"; }
permissionset 54409 "NB39 L7" { Assignable = true; }

// Siblings that differ by measured punctuation at one position: a proper prefix first, then space, underscore and hyphen
// (the probe measured space < underscore < hyphen; review of PR 10443, HIGH 7).
permissionset 54411 "NB39 ORDER" { Assignable = true; IncludedPermissionSets = "NB39 TB", "NB39 TB-4", "NB39 TB 2", "NB39 TB_3"; }
permissionset 54413 "NB39 TB" { Assignable = true; }
permissionset 54414 "NB39 TB 2" { Assignable = true; }
permissionset 54415 "NB39 TB_3" { Assignable = true; }
permissionset 54416 "NB39 TB-4" { Assignable = true; }

// Siblings whose names share '@' before they differ: its sort position was not measured, so the order refuses (review of
// PR 10443, HIGH 7). The corpus measures this shape on BC.
permissionset 54417 "NB39 UNM" { Assignable = true; IncludedPermissionSets = "NB39 B@A", "NB39 B@B"; }
permissionset 54418 "NB39 B@A" { Assignable = true; }
permissionset 54419 "NB39 B@B" { Assignable = true; }
