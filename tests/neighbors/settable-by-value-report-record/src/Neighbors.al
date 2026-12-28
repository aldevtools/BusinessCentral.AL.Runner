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

    [Test]
    procedure ExecuteRecordRef()
    var
        RecRef: RecordRef;
    begin
        Seed(RecRef);
        Report.Execute(Report::"STB Doc", '', RecRef);
        Check();
    end;

    // Handed from a procedure the trigger calls, not from OnAfterGetRecord itself: main's answer.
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

    // A field sorted descending by SetAscending: main's answer.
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
