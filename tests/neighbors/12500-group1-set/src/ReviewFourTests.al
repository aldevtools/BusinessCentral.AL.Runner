// Review round 4: what the one gate of the set (`Session::set_is_measured`) serves and what it does not. One table per
// test: a set of views exists only on a table with no set before it.
table 79870 "NB G1 Flow Fresh"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } field(3; FF; Integer) { FieldClass = FlowFilter; } }
    keys { key(PK; Id) { } }
}

table 79871 "NB G1 Flow Holder"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } field(3; FF; Integer) { FieldClass = FlowFilter; } }
    keys { key(PK; Id) { } }
}

table 79872 "NB G1 Flow Mixed"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } field(3; FF; Integer) { FieldClass = FlowFilter; } }
    keys { key(PK; Id) { } }
}

table 79873 "NB G1 Own Lookup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Grp; Integer) { }
        field(4; FLook; Integer) { FieldClass = FlowField; CalcFormula = lookup("NB G1 Own Lookup".Id where(Grp = field(Grp))); }
    }
    keys { key(PK; Id) { } }
}

table 79874 "NB G1 Rewrite Big"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } field(3; Big; BigInteger) { } field(4; Cd; Code[10]) { } }
    keys { key(PK; Id) { } }
}

table 79875 "NB G1 Rewrite Code"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } field(3; Big; BigInteger) { } field(4; Cd; Code[10]) { } }
    keys { key(PK; Id) { } }
}

xmlport 79874 "NB G1 Rewrite Big"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB G1 Rewrite Big")
            {
                fieldelement(Id; Row.Id) { }

                trigger OnAfterGetRecord()
                var
                    X: Record "NB G1 Rewrite Big";
                begin
                    Rows += Format(Row.Id);
                    if StrLen(Rows) > 1 then
                        exit;
                    X.FilterGroup(1);
                    X.SetView('WHERE(Field3=FILTER(500))');
                end;
            }
        }
    }

    var
        Rows: Text;

    procedure Exported(): Text
    begin
        exit(Rows);
    end;
}

xmlport 79875 "NB G1 Rewrite Code"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB G1 Rewrite Code")
            {
                fieldelement(Id; Row.Id) { }

                trigger OnAfterGetRecord()
                var
                    X: Record "NB G1 Rewrite Code";
                begin
                    Rows += Format(Row.Id);
                    if StrLen(Rows) > 1 then
                        exit;
                    X.FilterGroup(1);
                    X.SetView('WHERE(Field4=FILTER(A))');
                end;
            }
        }
    }

    var
        Rows: Text;

    procedure Exported(): Text
    begin
        exit(Rows);
    end;
}

xmlport 79876 "NB G1 Rewrite Temp"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB G1 Rewrite Big")
            {
                UseTemporary = true;

                fieldelement(Id; Row.Id) { }

                trigger OnPreXmlItem()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Row.Id := I;
                        Row.Insert();
                    end;
                end;

                trigger OnAfterGetRecord()
                var
                    X: Record "NB G1 Rewrite Big";
                begin
                    Rows += Format(Row.Id);
                    if StrLen(Rows) > 1 then
                        exit;
                    X.FilterGroup(1);
                    X.SetView('WHERE(Field3=FILTER(500))');
                end;
            }
        }
    }

    var
        Rows: Text;

    procedure Exported(): Text
    begin
        exit(Rows);
    end;
}

codeunit 79870 "NB G1 Review Four Tests"
{
    Subtype = Test;

    // BC stops the Truncate with a CLR exception (local BC): no run may pass it, whichever variable calls it.
    [Test]
    procedure Truncate_FlowFilterView_Fresh()
    var
        A: Record "NB G1 Flow Fresh";
        B: Record "NB G1 Flow Fresh";
    begin
        B.Id := 1;
        B.Insert();
        A.FilterGroup(1);
        A.SetView('WHERE(Field3=FILTER(1))');
        Clear(B);
        B.Truncate();
    end;

    [Test]
    procedure Truncate_FlowFilterView_Holder()
    var
        A: Record "NB G1 Flow Holder";
    begin
        A.Id := 1;
        A.Insert();
        A.FilterGroup(1);
        A.SetView('WHERE(Field3=FILTER(1))');
        A.Truncate();
    end;

    [Test]
    procedure Truncate_FlowFilterAndStoredView_Fresh()
    var
        A: Record "NB G1 Flow Mixed";
        B: Record "NB G1 Flow Mixed";
    begin
        B.Id := 1;
        B.Tag := 1;
        B.Insert();
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1),Field3=FILTER(1))');
        Clear(B);
        B.Truncate();
    end;

    // A lookup of its own table has no cell under a set: every variable keeps its own filters, as without the set.
    [Test]
    procedure OwnTableLookup_KeepsItsOwnFormula()
    var
        A: Record "NB G1 Own Lookup";
        B: Record "NB G1 Own Lookup";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            B.Id := I;
            B.Tag := I div 2;
            B.Grp := 7;
            B.Insert();
        end;
        Clear(B);
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1))');
        B.FilterGroup(1);
        B.SetView('WHERE(Field4=FILTER(1))');
        Check(B.Count(), 3);
        B.FindFirst();
        B.CalcFields(FLook);
        Check(B.FLook, 1);
    end;

    // The rows after the first one are read in the set the trigger left: Tag 1 and Big 500, not row 3.
    [Test]
    procedure Export_ViewSetRewritten_BigInteger()
    var
        A: Record "NB G1 Rewrite Big";
        I: Integer;
        X: XmlPort "NB G1 Rewrite Big";
    begin
        for I := 1 to 6 do begin
            A.Id := I;
            A.Tag := 1 + (I - 1) div 3;
            A.Big := 500;
            if I = 3 then
                A.Big := 0;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1))');
        RunBig(X);
        if X.Exported() <> '12' then
            Error('exported %1', X.Exported());
    end;

    // No cell rewrites the set of an export with a Code filter: the export stops, it never reads on in the old set.
    [Test]
    procedure Export_ViewSetRewritten_Code()
    var
        A: Record "NB G1 Rewrite Code";
        I: Integer;
        Target: Record "NB G1 Export" temporary;
        X: XmlPort "NB G1 Rewrite Code";
        Out: OutStream;
    begin
        for I := 1 to 6 do begin
            A.Id := I;
            A.Tag := 1 + (I - 1) div 3;
            A.Cd := 'A';
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1))');
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
    end;

    // The export began under no set, so a set of a type no test changes leaves it its rows: the answer without the set.
    [Test]
    procedure Export_SetMadeByTheTrigger_Code_KeepsItsRows()
    var
        A: Record "NB G1 Rewrite Code";
        I: Integer;
        Target: Record "NB G1 Export" temporary;
        X: XmlPort "NB G1 Rewrite Code";
        Out: OutStream;
    begin
        for I := 1 to 6 do begin
            A.Id := I;
            A.Cd := 'A';
            A.Insert();
        end;
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
        if X.Exported() <> '123456' then
            Error('exported %1', X.Exported());
    end;

    // A temporary element reads no set, also after its trigger changed the set of the table.
    [Test]
    procedure Export_TemporaryElement_KeepsItsRows()
    var
        A: Record "NB G1 Rewrite Big";
        Target: Record "NB G1 Export" temporary;
        X: XmlPort "NB G1 Rewrite Temp";
        Out: OutStream;
    begin
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1))');
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
        if X.Exported() <> '123' then
            Error('exported %1', X.Exported());
    end;

    local procedure RunBig(var X: XmlPort "NB G1 Rewrite Big")
    var
        Target: Record "NB G1 Export" temporary;
        Out: OutStream;
    begin
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('%1, not %2', Actual, Expected);
    end;
}
