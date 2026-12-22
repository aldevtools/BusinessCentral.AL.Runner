// A RecordRef passed to a `var Variant` parameter comes back as main's write-back gave it: the Variant-held handle does not
// survive the call, so `Alias := Original` makes a typed pair and the pinned alias rule applies
// (TestRecordRefGetTableAlias.al:37-52). Both tests keep main's answer.
codeunit 50010 "NB VWR1 VarVariant"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure VarVariantThenAssignedAliasGetTable()
    var
        Row: Record "NB VW Row";
        Original: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Original.GetTable(Row);
        TakeVariant(Original);
        Alias := Original;
        Row.Category := 7;
        Alias.GetTable(Row);
        Lib.Expect(Format(Original.Field(2).Value), '7');
    end;

    [Test]
    procedure VarVariantAssignsOtherRef()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        AssignOther(Ref);
        Alias := Ref;
        Row.Category := 7;
        Alias.GetTable(Row);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure TakeVariant(var V: Variant)
    begin
    end;

    local procedure AssignOther(var V: Variant)
    var
        Other: Record "NB VW Row";
        OtherRef: RecordRef;
    begin
        Other.Get(2);
        OtherRef.GetTable(Other);
        V := OtherRef;
    end;
}
