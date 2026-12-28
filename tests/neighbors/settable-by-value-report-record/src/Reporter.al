// The shape the reporter describes on al-runner issue 12371: a `where(.. const(..))` view, `CalcFields` of a Blob on the
// data item, and a report started with a RecordRef that holds SetRecFilter.
table 50130 "STB Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[20]) { }
        field(3; "Customer No."; Code[20]) { }
        field(4; "Work"; Blob) { }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

codeunit 50132 "STB Doc Mgt"
{
    procedure Read(RecVariant: Variant)
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
        Results: Codeunit "STB Results";
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Doc);
        Results.Set(StrSubstNo('no=%1 cust=%2;', Doc."No.", Doc."Customer No."));
    end;
}

report 50133 "STB Doc"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Header; "STB Doc")
        {
            CalcFields = Work;
            DataItemTableView = sorting("Doc Type", "No.") where("Doc Type" = const(Quote));
            RequestFilterFields = "No.";

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Doc")
    var
        Mgt: Codeunit "STB Doc Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

codeunit 50134 "STB Doc Tests"
{
    Subtype = Test;

    [Test]
    procedure ReporterShape_RunModalRecord()
    var
        Doc: Record "STB Doc";
    begin
        Seed(Doc);
        Report.RunModal(Report::"STB Doc", false, false, Doc);
        Check();
    end;

    [Test]
    procedure ReporterShape_ExecuteRecordRef()
    var
        Doc: Record "STB Doc";
        RecRef: RecordRef;
    begin
        Seed(Doc);
        RecRef.GetTable(Doc);
        Report.Execute(Report::"STB Doc", '', RecRef);
        Check();
    end;

    local procedure Seed(var Doc: Record "STB Doc")
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'A';
        Doc."Customer No." := 'C1';
        Doc.Insert();
        Doc.SetRange("Doc Type", Doc."Doc Type"::Quote);
        Doc.FindFirst();
        Doc.SetRecFilter();
    end;

    local procedure Check()
    var
        Results: Codeunit "STB Results";
        Got: Text;
    begin
        Got := Results.Take();
        if Got <> 'no=A cust=C1;' then
            Error('got %1', Got);
    end;
}
