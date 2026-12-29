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
// (Indent 0 to 5) and depth 6 the same six (the last edge is at Indent 5). Measured on a local on-prem instance: the walk
// continues while Indent <= maxLevel and stops at the end of the chain (review of PR 10443, HIGH 1).
permissionset 54396 "NB39 L1" { Assignable = true; IncludedPermissionSets = "NB39 L2"; }
permissionset 54397 "NB39 L2" { Assignable = true; IncludedPermissionSets = "NB39 L3"; }
permissionset 54398 "NB39 L3" { Assignable = true; IncludedPermissionSets = "NB39 L4"; }
permissionset 54399 "NB39 L4" { Assignable = true; IncludedPermissionSets = "NB39 L5"; }
permissionset 54407 "NB39 L5" { Assignable = true; IncludedPermissionSets = "NB39 L6"; }
permissionset 54408 "NB39 L6" { Assignable = true; IncludedPermissionSets = "NB39 L7"; }
permissionset 54409 "NB39 L7" { Assignable = true; }

// A chain of twelve sets: the long chain in System scope (Q1 includes Q2, ..., Q11 includes Q12).
permissionset 54451 "NB39 Q1" { Assignable = true; IncludedPermissionSets = "NB39 Q2"; }
permissionset 54452 "NB39 Q2" { Assignable = true; IncludedPermissionSets = "NB39 Q3"; }
permissionset 54453 "NB39 Q3" { Assignable = true; IncludedPermissionSets = "NB39 Q4"; }
permissionset 54454 "NB39 Q4" { Assignable = true; IncludedPermissionSets = "NB39 Q5"; }
permissionset 54455 "NB39 Q5" { Assignable = true; IncludedPermissionSets = "NB39 Q6"; }
permissionset 54456 "NB39 Q6" { Assignable = true; IncludedPermissionSets = "NB39 Q7"; }
permissionset 54457 "NB39 Q7" { Assignable = true; IncludedPermissionSets = "NB39 Q8"; }
permissionset 54458 "NB39 Q8" { Assignable = true; IncludedPermissionSets = "NB39 Q9"; }
permissionset 54459 "NB39 Q9" { Assignable = true; IncludedPermissionSets = "NB39 Q10"; }
permissionset 54460 "NB39 Q10" { Assignable = true; IncludedPermissionSets = "NB39 Q11"; }
permissionset 54461 "NB39 Q11" { Assignable = true; IncludedPermissionSets = "NB39 Q12"; }
permissionset 54462 "NB39 Q12" { Assignable = true; }

// Siblings that differ by punctuation after a shared System prefix: a proper prefix first, then space, underscore and
// hyphen. The measured punctuation cell is Tenant scope after a shared prefix; this System cell probes BC (review of
// PR 10443, HIGH 3).
permissionset 54411 "NB39 ORDER" { Assignable = true; IncludedPermissionSets = "NB39 TB", "NB39 TB-4", "NB39 TB 2", "NB39 TB_3"; }
permissionset 54413 "NB39 TB" { Assignable = true; }
permissionset 54414 "NB39 TB 2" { Assignable = true; }
permissionset 54415 "NB39 TB_3" { Assignable = true; }
permissionset 54416 "NB39 TB-4" { Assignable = true; }

// A proper prefix in System scope, isolated from punctuation differences: TB, TBZ and TBZQ are prefixes of the next.
// Measured on the local on-prem instance (review of PR 10443, HIGH 3).
permissionset 54463 "NB39 PFX" { Assignable = true; IncludedPermissionSets = "NB39 TB", "NB39 TBZ", "NB39 TBZQ", "NB39 TA"; }
permissionset 54464 "NB39 TA" { Assignable = true; }
permissionset 54465 "NB39 TBZ" { Assignable = true; }
permissionset 54466 "NB39 TBZQ" { Assignable = true; }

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

// Proper prefix in System scope with each class of character following the shorter name (review of PR 10443,
// round 4, HIGH 2): space, underscore, hyphen, dot, parenthesis, digit and an unmeasured rank.
permissionset 54467 "NB39 PS1" { Assignable = true; IncludedPermissionSets = "NB39 QA", "NB39 QA 1"; }
permissionset 54468 "NB39 QA" { Assignable = true; }
permissionset 54469 "NB39 QA 1" { Assignable = true; }
permissionset 54470 "NB39 PS2" { Assignable = true; IncludedPermissionSets = "NB39 QB", "NB39 QB_1"; }
permissionset 54471 "NB39 QB" { Assignable = true; }
permissionset 54472 "NB39 QB_1" { Assignable = true; }
permissionset 54473 "NB39 PS3" { Assignable = true; IncludedPermissionSets = "NB39 QC", "NB39 QC-1"; }
permissionset 54474 "NB39 QC" { Assignable = true; }
permissionset 54475 "NB39 QC-1" { Assignable = true; }
permissionset 54476 "NB39 PS4" { Assignable = true; IncludedPermissionSets = "NB39 QD", "NB39 QD.1"; }
permissionset 54477 "NB39 QD" { Assignable = true; }
permissionset 54478 "NB39 QD.1" { Assignable = true; }
permissionset 54479 "NB39 PS5" { Assignable = true; IncludedPermissionSets = "NB39 QE", "NB39 QE(1)"; }
permissionset 54480 "NB39 QE" { Assignable = true; }
permissionset 54481 "NB39 QE(1)" { Assignable = true; }
permissionset 54482 "NB39 PS6" { Assignable = true; IncludedPermissionSets = "NB39 QF", "NB39 QF1"; }
permissionset 54483 "NB39 QF" { Assignable = true; }
permissionset 54484 "NB39 QF1" { Assignable = true; }
permissionset 54485 "NB39 PS7" { Assignable = true; IncludedPermissionSets = "NB39 QG", "NB39 QG+1"; }
permissionset 54486 "NB39 QG" { Assignable = true; }
permissionset 54487 "NB39 QG+1" { Assignable = true; }
permissionset 54488 "NB39 PS8" { Assignable = true; IncludedPermissionSets = "NB39 QH", "NB39 QH!1"; }
permissionset 54489 "NB39 QH" { Assignable = true; }
permissionset 54490 "NB39 QH!1" { Assignable = true; }
