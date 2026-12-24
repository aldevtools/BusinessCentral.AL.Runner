table 50100 "Obs Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Amount; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "Obs Log";
    begin
        Log.Add('trigger rec=' + Log.Co(Rec.CurrentCompany()) + ' xrec=' + Log.Co(xRec.CurrentCompany()) + ' xname=' + xRec.Name + ' xamount=' + Format(xRec.Amount));
    end;

    procedure Describe(Copy: Record "Obs Row"): Text
    var
        Log: Codeunit "Obs Log";
    begin
        exit(Log.Describe(Copy));
    end;
}

codeunit 50100 "Obs Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += '[' + Line + ']';
    end;

    procedure Take(): Text
    begin
        exit(Lines);
    end;

    procedure Co(Name: Text): Text
    begin
        if Name = CompanyName() then
            exit('S');
        exit('O');
    end;

    // The company of the record and the name of row 1 it reads there.
    procedure Describe(var R: Record "Obs Row"): Text
    var
        Company: Text;
    begin
        Company := Co(R.CurrentCompany());
        R.Reset();
        if R.Get(1) then
            exit(Company + ' ' + R.Name);
        exit(Company + ' none');
    end;
}

interface "Obs IDescribe"
{
    procedure Describe(Copy: Record "Obs Row"): Text;
}

codeunit 50101 "Obs Callee" implements "Obs IDescribe"
{
    procedure Describe(Copy: Record "Obs Row"): Text
    var
        Log: Codeunit "Obs Log";
    begin
        exit(Log.Describe(Copy));
    end;
}

page 50100 "Obs Page"
{
    PageType = List;
    SourceTable = "Obs Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    procedure Describe(Copy: Record "Obs Row"): Text
    var
        Log: Codeunit "Obs Log";
    begin
        exit(Log.Describe(Copy));
    end;
}

report 50100 "Obs Report"
{
    ProcessingOnly = true;

    procedure Describe(Copy: Record "Obs Row"): Text
    var
        Log: Codeunit "Obs Log";
    begin
        exit(Log.Describe(Copy));
    end;
}

codeunit 50102 "Obs Runner"
{
    TableNo = "Obs Row";

    trigger OnRun()
    var
        Log: Codeunit "Obs Log";
    begin
        Log.Add(Log.Co(Rec.CurrentCompany()) + ' ' + Rec.Name);
    end;
}
