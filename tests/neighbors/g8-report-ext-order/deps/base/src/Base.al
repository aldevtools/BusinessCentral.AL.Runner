table 72100 "G8 Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 72101 "G8 Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin L += E + ';'; end; procedure Take(): Text begin exit(L); end; procedure Clear() begin L := ''; end; }
report 72101 "G8 Report 1"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "G8 Row")
        {
            trigger OnPreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('base'); end;
        }
    }
}
report 72102 "G8 Report 2"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "G8 Row")
        {
            trigger OnPreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('base'); end;
        }
    }
}
report 72103 "G8 Report 3"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "G8 Row")
        {
            trigger OnPreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('base'); end;
        }
    }
}
report 72104 "G8 Report 4"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "G8 Row")
        {
            trigger OnPreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('base'); end;
        }
    }
}
