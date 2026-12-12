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
