// Shapes next to the gate of al-runner issue 12371: a data item with a filtering `DataItemTableView`, its record handed
// by value in a `Report.SaveAs` run.
table 50130 "STB Doc"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Kind"; Integer) { }
        field(3; "Work"; Blob) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 50131 "STB Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Set(Value: Text)
    begin
        Text += Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;
}

codeunit 50132 "STB Reader"
{
    procedure Read(RecVariant: Variant)
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
        Log: Codeunit "STB Log";
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Doc);
        Log.Set(StrSubstNo('no=%1 f={%2} n=%3;', Doc."No.", Doc.GetFilters(), Doc.Count()));
    end;
}

report 50133 "STB Doc"
{
    dataset
    {
        dataitem(Header; "STB Doc")
        {
            CalcFields = Work;
            DataItemTableView = sorting("No.") where(Kind = const(1));

            column(No; "No.") { }

            trigger OnAfterGetRecord()
            begin
                if Nested then
                    Outer()
                else
                    if Descending then begin
                        SetAscending("No.", false);
                        ByValue(Header);
                    end else
                        ByValue(Header);
            end;
        }
    }

    var
        Nested: Boolean;
        Descending: Boolean;

    procedure SetNested()
    begin
        Nested := true;
    end;

    procedure SetDescending()
    begin
        Descending := true;
    end;

    local procedure Outer()
    begin
        ByValue(Header);
    end;

    local procedure ByValue(Rec: Record "STB Doc")
    var
        Reader: Codeunit "STB Reader";
    begin
        Reader.Read(Rec);
    end;
}

codeunit 50134 "STB Doc Tests"
{
    Subtype = Test;

    // The reporter's shape: SaveAs with a RecordRef that holds SetRecFilter.
    [Test]
    procedure SaveAsRecordRef()
    var
        RecRef: RecordRef;
        TempBlob: Record "STB Doc" temporary;
        OutStr: OutStream;
    begin
        Seed(RecRef);
        TempBlob.Work.CreateOutStream(OutStr);
        Report.SaveAs(Report::"STB Doc", '', ReportFormat::Xml, OutStr, RecRef);
        Check();
    end;

    local procedure Hand(Doc: Record "STB Doc")
    var
        Reader: Codeunit "STB Reader";
    begin
        Reader.Read(Doc);
    end;

    // Handed from a procedure the trigger calls, not from OnAfterGetRecord itself.
    [Test]
    procedure SaveAsNestedCall()
    var
        Rep: Report "STB Doc";
        TempBlob: Record "STB Doc" temporary;
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        Seed(RecRef);
        TempBlob.Work.CreateOutStream(OutStr);
        Rep.SetNested();
        Rep.SaveAs('', ReportFormat::Xml, OutStr, RecRef);
        Check();
    end;

    // A field sorted descending by SetAscending, in a SaveAs run.
    [Test]
    procedure SaveAsDescending()
    var
        Rep: Report "STB Doc";
        TempBlob: Record "STB Doc" temporary;
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        Seed(RecRef);
        TempBlob.Work.CreateOutStream(OutStr);
        Rep.SetDescending();
        Rep.SaveAs('', ReportFormat::Xml, OutStr, RecRef);
        Check();
    end;

    // A SetLoadFields and a read together with SetAscending: no cell, the refusal stays. After the served shapes, so
    // that its refusal does not flag them.
    [Test]
    procedure CodeunitLoadedDescending()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Doc.SetLoadFields(Kind);
        Doc.SetAscending("No.", false);
        Doc.FindLast();
        Hand(Doc);
        Check();
    end;

    // A codeunit hands its own record, filter in group 3: no cell, the refusal stays.
    [Test]
    procedure CodeunitGroupThree()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Doc.FilterGroup(3);
        Doc.SetRange(Kind, 1);
        Doc.FilterGroup(0);
        Doc.Get('A');
        Hand(Doc);
        Check();
    end;

    // A codeunit hands its own record, sorted descending with a filter in group -1: no cell, the refusal stays.
    [Test]
    procedure CodeunitGroupMinusOneDescending()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Doc.SetAscending("No.", false);
        Doc.FilterGroup(-1);
        Doc.SetRange(Kind, 1);
        Doc.SetRange("No.", 'A');
        Doc.FilterGroup(0);
        Doc.FindFirst();
        Hand(Doc);
        Check();
    end;

    // A codeunit hands its own record, sorted descending with Ascending(false) and a filter: no cell, the refusal stays.
    [Test]
    procedure CodeunitAscendingFalse()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Doc.SetAscending("No.", false);
        Doc.Ascending(false);
        Doc.SetRange(Kind, 1);
        Doc.FindFirst();
        Hand(Doc);
        Check();
    end;

    // Last: a filter in group 1 stays on the table for the session.
    [Test]
    procedure CodeunitGroupOne()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Doc.FilterGroup(1);
        Doc.SetRange(Kind, 1);
        Doc.FilterGroup(0);
        Doc.Get('A');
        Hand(Doc);
        Check();
    end;

    local procedure Seed(var RecRef: RecordRef)
    var
        Doc: Record "STB Doc";
        Log: Codeunit "STB Log";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'A';
        Doc.Kind := 1;
        Doc.Insert();
        Doc."No." := 'B';
        Doc.Insert();
        Log.Take();
        Doc.Get('A');
        Doc.SetRecFilter();
        RecRef.GetTable(Doc);
    end;

    local procedure Check()
    var
        Log: Codeunit "STB Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> 'no=A f={} n=2;' then
            Error('got %1', Got);
    end;
}
