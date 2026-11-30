table 50950 "Probe Ref Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Category; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Apart from recordref-var-writeback.al: a refusal there would leave the tests after it not run.
codeunit 50954 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VarVariantThenAssignedAliasGetTable()
    var
        Row: Record "Probe Ref Row";
        Original: RecordRef;
        Alias: RecordRef;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Category := 1;
        Row.Insert();
        Original.GetTable(Row);
        TakeVariant(Original);
        Alias := Original;
        Row.Category := 7;
        Alias.GetTable(Row);
        if Format(Original.Field(2).Value) <> '7' then
            Error('The original read %1.', Original.Field(2).Value);
    end;

    local procedure TakeVariant(var V: Variant)
    begin
    end;
}
