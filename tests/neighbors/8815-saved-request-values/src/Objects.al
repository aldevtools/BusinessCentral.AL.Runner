codeunit 88150 "NB Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Reset()
    begin
        Txt := '';
    end;

    procedure Add(T: Text)
    begin
        Txt += T;
    end;

    procedure Get(): Text
    begin
        exit(Txt);
    end;
}

table 88150 "NB Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

report 88150 "NB Text"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Code;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB Log";
        T: Text;

    procedure Touch()
    begin
    end;

    trigger OnPreReport()
    begin
        Log.Add(T + '|' + Row.GetFilter(Code));
    end;
}

report 88151 "NB Int"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
                field(N; N) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB Log";
        T: Text;
        N: Integer;

    trigger OnPreReport()
    begin
        Log.Add(T + '|' + Format(N));
    end;
}

report 88152 "NB Filter Only"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Code;
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    var
        Log: Codeunit "NB Log";

    trigger OnPreReport()
    begin
        Log.Add(Row.GetFilter(Code));
    end;
}

report 88153 "NB Ext Int"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB Log";
        T: Text;

    trigger OnPreReport()
    begin
        Log.Add(T);
    end;
}

report 88154 "NB Ext Changing"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Code;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB Log";
        T: Text;

    trigger OnPreReport()
    begin
        Log.Add(T);
    end;
}

reportextension 88150 "NB Ext Int Ext" extends "NB Ext Int"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(ExtN; ExtN) { ApplicationArea = All; }
            }
        }
    }

    var
        ExtN: Integer;
}

reportextension 88151 "NB Ext Changing Ext" extends "NB Ext Changing"
{
    dataset
    {
        modify(Row)
        {
            trigger OnAfterPreDataItem()
            var
                Log: Codeunit "NB Log";
            begin
                Log.Add('|' + ExtT);
            end;
        }
    }

    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(ExtT; ExtT) { ApplicationArea = All; }
            }
        }
    }

    var
        ExtT: Text;
}


report 88155 "NB Fail"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
            }
        }
    }

    var
        T: Text;

    trigger OnPreReport()
    begin
        Error('NB failed');
    end;
}

report 88156 "NB Layout"
{
    DefaultLayout = RDLC;
    RDLCLayout = './src/NBLayout.rdlc';
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            column(Code; Code) { }
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(T; T) { ApplicationArea = All; }
            }
        }
    }

    var
        T: Text;
}
