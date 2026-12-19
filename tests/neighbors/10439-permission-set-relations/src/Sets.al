dotnet
{
    assembly("Microsoft.Dynamics.Nav.NavUserAccount")
    {
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; NB10439Helper) { }
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; NB10439Relation) { }
        type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; NB10439Relations) { }
    }
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; NB10439PermHelper) { }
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
// (Indent 0 to 5) and depth 6 the same six (the last edge is at Indent 5); the measured depth cells end at 4, so the depth
// 5, depth 6 and -2147483648 cells probe BC (review of PR 10443, HIGH 4).
permissionset 54396 "NB39 L1" { Assignable = true; IncludedPermissionSets = "NB39 L2"; }
permissionset 54397 "NB39 L2" { Assignable = true; IncludedPermissionSets = "NB39 L3"; }
permissionset 54398 "NB39 L3" { Assignable = true; IncludedPermissionSets = "NB39 L4"; }
permissionset 54399 "NB39 L4" { Assignable = true; IncludedPermissionSets = "NB39 L5"; }
permissionset 54407 "NB39 L5" { Assignable = true; IncludedPermissionSets = "NB39 L6"; }
permissionset 54408 "NB39 L6" { Assignable = true; IncludedPermissionSets = "NB39 L7"; }
permissionset 54409 "NB39 L7" { Assignable = true; }

// Siblings that differ by punctuation after a shared System prefix: a proper prefix first, then space, underscore and
// hyphen. The measured punctuation cell is Tenant scope after a shared prefix; this System cell probes BC (review of
// PR 10443, HIGH 3).
permissionset 54411 "NB39 ORDER" { Assignable = true; IncludedPermissionSets = "NB39 TB", "NB39 TB-4", "NB39 TB 2", "NB39 TB_3"; }
permissionset 54413 "NB39 TB" { Assignable = true; }
permissionset 54414 "NB39 TB 2" { Assignable = true; }
permissionset 54415 "NB39 TB_3" { Assignable = true; }
permissionset 54416 "NB39 TB-4" { Assignable = true; }

// The same punctuation at the beginning and at the end of the Role ID, in System scope (review of PR 10443, HIGH 3).
permissionset 54430 "NB39 POSB" { Assignable = true; IncludedPermissionSets = "_NB39 A", "-NB39 A"; }
permissionset 54431 "_NB39 A" { Assignable = true; }
permissionset 54432 "-NB39 A" { Assignable = true; }
permissionset 54433 "NB39 POSE" { Assignable = true; IncludedPermissionSets = "NB39 END_", "NB39 END-"; }
permissionset 54434 "NB39 END_" { Assignable = true; }
permissionset 54435 "NB39 END-" { Assignable = true; }

// Siblings whose names share '@' before they differ: its sort position was not measured, so the order refuses (review of
// PR 10443, HIGH 7). The corpus measures this shape on BC.
permissionset 54417 "NB39 UNM" { Assignable = true; IncludedPermissionSets = "NB39 B@A", "NB39 B@B"; }
permissionset 54418 "NB39 B@A" { Assignable = true; }
permissionset 54419 "NB39 B@B" { Assignable = true; }
