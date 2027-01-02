table 50300 "SOR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50301 "SOR Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50302 "SOR Added"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50303 "SOR Log"
{
    SingleInstance = true;

    var
        Steps: Text;

    procedure Add(Step: Text)
    begin
        Steps += Step + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Steps;
        Steps := '';
    end;
}

codeunit 50304 "SOR Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(RecordRef: RecordRef)
    var
        Log: Codeunit "SOR Log";
    begin
        Log.Add('substitute ' + Format(RecordRef.Number()));
    end;
}

reportextension 50316 "SOR Extension" extends "SOR Extended"
{
    dataset
    {
        addlast(Row)
        {
            dataitem(Added; "SOR Added")
            {
                column(AddedId; Id) { }
            }
        }
    }
}

report 50311 "SOR Word"
{
    WordLayout = './src/RxdDeclWord.docx';
    DefaultLayout = Word;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
            column(RowTxt; Txt) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('page');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50312 "SOR Rdlc"
{
    RDLCLayout = './src/RxdDeclRdlc.rdl';
    DefaultLayout = RDLC;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
            column(RowTxt; Txt) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50313 "SOR NoLayout"
{

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
            column(RowTxt; Txt) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50314 "SOR Extended"
{
    WordLayout = './src/RxdDeclWord.docx';
    DefaultLayout = Word;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
            column(RowTxt; Txt) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50315 "SOR Processing"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
            column(RowTxt; Txt) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50317 "SOR SaveValues"
{
    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
        }
    }

    requestpage
    {
        SaveValues = true;

        layout
        {
            area(Content)
            {
                field(ChoiceField; Choice) { }
            }
        }
    }

    var
        Choice: Text;
}
