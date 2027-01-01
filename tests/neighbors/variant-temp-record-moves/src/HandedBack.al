// What a `var Variant` parameter hands back when nothing used its record. Every test ends with Error: the text is the
// observation. "a,g": a = rows the caller's Variant sees; g = rows of the source.
table 50150 "P Back Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50151 "P Back"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        G: Record "P Back Row" temporary;

    local procedure Source(): Record "P Back Row" temporary
    begin
        exit(G);
    end;

    local procedure Filled()
    begin
        G.Id := 1;
        if not G.Insert() then;
    end;

    local procedure Echo(P: Variant): Variant
    begin
        exit(P);
    end;

    local procedure Touch(var X: Variant)
    begin
    end;

    local procedure Take(var X: Variant; Q: Variant)
    begin
        X := Q;
    end;

    local procedure TakeEchoed(var X: Variant)
    begin
        X := Echo(Source());
    end;

    local procedure Seen(V: Variant): Text
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(Format(R.Count()) + ',' + Format(G.Count()));
    end;

    local procedure Inserted(var V: Variant): Text
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.GetTable(V);
        F := R.Field(1);
        F.Value := 2;
        R.Insert();
        exit(Format(R.Count()) + ',' + Format(G.Count()));
    end;

    local procedure Touched(V: Variant): Text
    begin
        Touch(V);
        exit(Seen(V));
    end;

    [Test]
    procedure H01_UntouchedParameterHandedBack()
    begin
        Filled();
        Error(Touched(Source()));
    end;

    [Test]
    procedure H02_TakenRecordHandedBack()
    var
        V: Variant;
    begin
        Filled();
        Take(V, Source());
        Error(Seen(V));
    end;

    [Test]
    procedure H03_EmptyRecordHandedBackThenInserted()
    var
        V: Variant;
    begin
        G.DeleteAll();
        TakeEchoed(V);
        Error(Inserted(V));
    end;
}
