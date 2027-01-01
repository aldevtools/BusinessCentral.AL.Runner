// The record of another company given to a run: GetFilename's ReportRecordRef stays the record of that company, the
// report's data item reads the session's company, and SetTable hands the record variable no company.
// corpus-pr3196:"Test PNC Cells"

report 50460 "PL Company Rows"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PN Log";
            begin
                Log.Add(StrSubstNo('ROW %1', "No."));
            end;
        }
    }
}

codeunit 50483 "PL Company Reader"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure OnFileName(ReportRecordRef: RecordRef)
    var
        Log: Codeunit "PN Log";
        Company: Text;
        Buffer: Text;
    begin
        Company := 'OWN';
        if ReportRecordRef.CurrentCompany() <> CompanyName() then
            Company := 'OTH';
        Buffer := Format(ReportRecordRef.Field(1).Value());
        if ReportRecordRef.FindFirst() then
            Log.Add(StrSubstNo('REC %1 buf=%2 first=%3 n=%4', Company, Buffer, ReportRecordRef.Field(1).Value(), ReportRecordRef.Count()))
        else
            Log.Add(StrSubstNo('REC %1 buf=%2 none', Company, Buffer));
    end;
}

codeunit 50484 "PL Company Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";
        Reader: Codeunit "PL Company Reader";

    local procedure OtherName(): Text[30]
    begin
        exit('PL OTHER');
    end;

    local procedure Seed()
    var
        Company: Record Company;
        Row: Record "PN Row";
        Other: Record "PN Row";
    begin
        if not Company.Get(OtherName()) then begin
            Company.Init();
            Company.Name := OtherName();
            Company.Insert();
        end;
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Other.ChangeCompany(OtherName());
        Other.DeleteAll();
        Other."No." := 2;
        Other.Insert();
        Other."No." := 3;
        Other.Insert();
        Log.Take();
        if BindSubscription(Reader) then;
    end;

    local procedure Same(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure OpenOnOwnName_Own()
    var
        Ref: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"PN Row", false, CompanyName());
        Report.Execute(Report::"PL Company Rows", '', Ref);
        Same('REC OWN buf=0 first=1 n=1;ROW 1;');
    end;

    [Test]
    procedure OpenOnOther_Other()
    var
        Ref: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"PN Row", false, OtherName());
        Report.Execute(Report::"PL Company Rows", '', Ref);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure DuplicateOfOther_Other()
    var
        Ref: RecordRef;
        Ref2: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"PN Row", false, OtherName());
        Ref2 := Ref.Duplicate();
        Report.Execute(Report::"PL Company Rows", '', Ref2);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure VariantOfOther_Other()
    var
        Ref: RecordRef;
        V: Variant;
    begin
        Seed();
        Ref.Open(Database::"PN Row", false, OtherName());
        V := Ref;
        Report.Execute(Report::"PL Company Rows", '', V);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure GetTableAfterChangeCompany_Other()
    var
        Row: Record "PN Row";
        Ref: RecordRef;
    begin
        Seed();
        Row.ChangeCompany(OtherName());
        Row.FindFirst();
        Ref.GetTable(Row);
        Report.Execute(Report::"PL Company Rows", '', Ref);
        Same('REC OTH buf=2 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure GetTableAfterChangeCompanyToOwn_Own()
    var
        Row: Record "PN Row";
        Ref: RecordRef;
    begin
        Seed();
        Row.ChangeCompany(CompanyName());
        Row.FindFirst();
        Ref.GetTable(Row);
        Report.Execute(Report::"PL Company Rows", '', Ref);
        Same('REC OWN buf=1 first=1 n=1;ROW 1;');
    end;

    [Test]
    procedure RunAfterChangeCompany_Other()
    var
        Row: Record "PN Row";
    begin
        Seed();
        Row.ChangeCompany(OtherName());
        Report.Run(Report::"PL Company Rows", false, false, Row);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure RunModalAfterChangeCompany_Other()
    var
        Row: Record "PN Row";
    begin
        Seed();
        Row.ChangeCompany(OtherName());
        Report.RunModal(Report::"PL Company Rows", false, false, Row);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure ExecuteRecordAfterChangeCompany_Other()
    var
        Row: Record "PN Row";
    begin
        Seed();
        Row.ChangeCompany(OtherName());
        Report.Execute(Report::"PL Company Rows", '', Row);
        Same('REC OTH buf=0 first=2 n=2;ROW 1;');
    end;

    [Test]
    procedure SetTableFromOther_OwnWithTheValues()
    var
        Row: Record "PN Row";
        Ref: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"PN Row", false, OtherName());
        Ref.FindFirst();
        Ref.SetTable(Row);
        Report.Run(Report::"PL Company Rows", false, false, Row);
        Same('REC OWN buf=2 first=1 n=1;ROW 1;');
    end;

    [Test]
    procedure TemporaryAfterChangeCompany_NotCalled()
    var
        TempRow: Record "PN Row" temporary;
    begin
        Seed();
        TempRow."No." := 7;
        TempRow.Insert();
        TempRow.ChangeCompany(OtherName());
        Report.Run(Report::"PL Company Rows", false, false, TempRow);
        Same('ROW 1;');
    end;
}
