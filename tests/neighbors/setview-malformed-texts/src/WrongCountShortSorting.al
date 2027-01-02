// As many directions as fields in SORTING, fewer than the key has, beside something no cell has them with: main's answer,
// without a mark. The same view without it raises (codeunit "SVM Order_StartOfAKey_TooFew").
table 50307 "SVM Short Sorting Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Amount; Integer) { }
        field(3; Region; Code[10]) { }
        field(4; "Created At"; DateTime) { }
        field(5; Posted; Date) { }
    }
    keys
    {
        key(PK; "Code") { }
        key(ByAmount; Amount, Region, "Code") { }
    }
}

codeunit 50308 "SVM Same_ShortSorting"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure SetsTheView(Condition: Text)
    var
        Row: Record "SVM Short Sorting Row";
    begin
        Row.SetView('SORTING(Amount,Region) ORDER(Descending,Descending) WHERE(' + Condition + ')');
        if StrPos(Row.GetView(), 'VERSION(1) SORTING(Amount,Region,Code) ORDER(Descending) WHERE(') <> 1 then
            Error('%1 left [%2]', Condition, Row.GetView());
    end;

    [Test]
    procedure SystemIdFilter()
    begin
        SetsTheView('SystemId=FILTER({00000000-0000-0000-0000-000000000001})');
    end;

    [Test]
    procedure SystemIdConst()
    begin
        SetsTheView('SystemId=CONST({00000000-0000-0000-0000-000000000001})');
    end;

    [Test]
    procedure DateTimeConst()
    begin
        SetsTheView('Created At=CONST(2026-01-01T10:00:00Z)');
    end;

    [Test]
    procedure DateConstWithASign()
    begin
        SetsTheView('Posted=CONST(01/01/26..01/31/26)');
    end;
}
