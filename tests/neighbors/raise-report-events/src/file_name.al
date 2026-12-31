// What a subscriber to GetFilename and to ReportManagement's OnGetFilename gets: caption, file name and record. The names in
// the comments are the tests of the standalone probe "Probe Report Filename Values".
report 50440 "RE Fn Caption"
{
    Caption = 'Own Caption';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

report 50441 "RE Fn Word"
{
    Caption = 'Own Word Caption';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

report 50442 "RE Fn Empty"
{
    Caption = '';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

report 50443 "RE Fn Slash"
{
    Caption = 'One / Two';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

codeunit 50444 "RE Fn Subs"
{
    EventSubscriberInstance = Manual;

    var
        Got: Text;

    procedure Take(): Text
    begin
        exit(Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure Platform(ReportID: Integer; Caption: Text[250]; FileExtension: Text[30]; ReportRecordRef: RecordRef; var Filename: Text)
    begin
        Got += Values(Caption, FileExtension, ReportRecordRef, Filename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure Forward(ReportID: Integer; Caption: Text[250]; FileExtension: Text[30]; ReportRecordRef: RecordRef; var Filename: Text)
    begin
        Got += Values(Caption, FileExtension, ReportRecordRef, Filename);
    end;

    local procedure Values(Caption: Text; Extension: Text; Ref: RecordRef; Filename: Text): Text
    var
        S: Text;
    begin
        S := Caption + '|' + Filename + '|' + Extension + '|' + Format(Ref.Number());
        if Ref.Number() <> 0 then
            S += '|' + Ref.GetFilters() + '|' + Format(Ref.Count()) + '|' + Format(Ref.Field(1).Value()) + '|' + Format(Ref.IsTemporary());
        exit(S + ';');
    end;
}

// Leaves before it reads anything, as Base Application's own subscriber for the reminder report does.
codeunit 50445 "RE Fn Leaving Subs"
{
    EventSubscriberInstance = Manual;

    var
        Got: Text;

    procedure Take(): Text
    begin
        exit(Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure Forward(ReportID: Integer; Caption: Text[250]; var Filename: Text; var Success: Boolean)
    begin
        if Success then
            exit;
        if ReportID <> Report::"RE Fn Word" then
            exit;
        Got += Caption + Filename;
    end;
}

codeunit 50446 "RE Fn Tests"
{
    Subtype = Test;

    var
        Subs: Codeunit "RE Fn Subs";

    local procedure Seed()
    var
        Row: Record "RE Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row."No." := I;
            Row.Insert();
        end;
        Release();
        BindSubscription(Subs);
    end;

    // The global stays bound from one test to the next.
    local procedure Release()
    begin
        if UnbindSubscription(Subs) then;
        Clear(Subs);
    end;

    local procedure Check(Want: Text)
    begin
        if Subs.Take() <> Want + ';' + Want + ';' then
            Error('got %1, want twice %2', Subs.Take(), Want);
    end;

    // R0
    [Test]
    procedure NoCaption()
    begin
        Seed();
        Report.Run(Report::"RE Rdlc");
        Check('RE Rdlc|RE Rdlc.pdf|.pdf|0');
    end;

    // R1, R2, R9
    [Test]
    procedure CaptionRdlc()
    begin
        Seed();
        Report.Run(Report::"RE Fn Caption");
        Check('Own Caption|Own Caption.pdf|.pdf|0');
    end;

    [Test]
    procedure CaptionWord()
    begin
        Seed();
        Report.Run(Report::"RE Fn Word");
        Check('Own Word Caption|Own Word Caption.pdf|.pdf|0');
    end;

    [Test]
    procedure EmptyCaption()
    begin
        Seed();
        Report.Run(Report::"RE Fn Empty");
        Check('||.pdf|0');
    end;

    // StaticRec, StaticRecPlacedNoFilter
    [Test]
    procedure RunWithRecord()
    var
        Row: Record "RE Row";
    begin
        Seed();
        Row.SetRange("No.", 2, 3);
        Row.Get(2);
        Report.Run(Report::"RE Fn Caption", false, false, Row);
        Check('Own Caption|Own Caption.pdf|.pdf|50400|No.: 2..3|2|2|No');
    end;

    [Test]
    procedure RunWithRecordWithoutFilter()
    var
        Row: Record "RE Row";
    begin
        Seed();
        Row.Get(2);
        Report.Run(Report::"RE Fn Caption", false, false, Row);
        Check('Own Caption|Own Caption.pdf|.pdf|50400||3|2|No');
    end;

    // ExecPlain, ExecRef
    [Test]
    procedure ExecutePlain()
    begin
        Seed();
        Report.Execute(Report::"RE Fn Caption", '');
        Check('Own Caption|Own Caption.pdf|.pdf|0');
    end;

    [Test]
    procedure ExecuteWithRecordRef()
    var
        Ref: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"RE Row");
        Ref.Field(1).SetRange(2);
        Report.Execute(Report::"RE Fn Caption", '', Ref);
        Check('Own Caption|Own Caption.pdf|.pdf|50400|No.: 2|1|0|No');
    end;

    // VarView
    [Test]
    procedure VariableWithView()
    var
        Row: Record "RE Row";
        Rep: Report "RE Fn Caption";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Rep.SetTableView(Row);
        Rep.Run();
        Check('Own Caption|Own Caption.pdf|.pdf|0');
    end;

    // corpus PR 3144, codeunit 59560: GetFilename_PlainCaption_PerStart (RunModal with a record), here with a filter.
    [Test]
    procedure RunModalWithAFilteredRecord()
    var
        Row: Record "RE Row";
    begin
        Seed();
        Row.SetRange("No.", 2, 3);
        Row.Get(3);
        Report.RunModal(Report::"RE Fn Caption", false, false, Row);
        Check('Own Caption|Own Caption.pdf|.pdf|50400|No.: 2..3|2|3|No');
    end;

    // GetFilename_CaptionWithSlash_PerStart
    [Test]
    procedure CaptionWithASlash()
    begin
        Seed();
        Report.Run(Report::"RE Fn Slash");
        Check('One / Two|One _ Two.pdf|.pdf|0');
    end;

    // The subscriber is called and leaves for another report.
    [Test]
    procedure CaptionWithASlashAndASubscriberThatLeaves()
    var
        Leaving: Codeunit "RE Fn Leaving Subs";
        Row: Record "RE Row";
    begin
        Release();
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        BindSubscription(Leaving);
        Report.Run(Report::"RE Fn Slash");
        if Leaving.Take() <> '' then
            Error('got %1', Leaving.Take());
    end;
}

// The run of an outside reporter: a Printer Selection row of this user for the report, and a subscriber to
// OnAfterGetPrinterName (cells p01 to p04).
codeunit 50447 "RE User Printer Subs"
{
    EventSubscriberInstance = Manual;

    var
        L: Codeunit "RE Run Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    begin
        L.Add('NAME ' + PrinterName + '/' + PrinterSelection."Printer Name");
    end;
}

codeunit 50448 "RE User Printer Tests"
{
    Subtype = Test;

    local procedure Go(R: Integer; Want: Text)
    var
        P: Record "Printer Selection";
        Row: Record "RE Row";
        L: Codeunit "RE Run Log";
        Subs: Codeunit "RE User Printer Subs";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        P."User ID" := CopyStr(UserId(), 1, MaxStrLen(P."User ID"));
        P."Report ID" := R;
        P."Printer Name" := 'RE PRINTER';
        P.Insert(false);
        L.Start('');
        BindSubscription(Subs);
        Report.Run(R);
        if L.Take() <> Want then
            Error('got %1, want %2', L.Take(), Want);
    end;

    [Test]
    procedure Rdlc()
    begin
        Go(Report::"RE Run Rdlc", 'NAME RE PRINTER/RE PRINTER;pre;row;post;');
    end;

    [Test]
    procedure Word()
    begin
        Go(Report::"RE Run Word", 'NAME RE PRINTER/RE PRINTER;pre;row;post;');
    end;
}
