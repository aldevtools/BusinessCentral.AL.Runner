// P33: its install code sets CurrFieldNo on a local record, which ends with the install code.
table 53610 "IS R6 P33 Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Text[50]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    // CurrFieldNo is set by assignment in table code on the implicit Rec.
    procedure MarkField()
    begin
        CurrFieldNo := 1;
    end;
}

codeunit 53611 "IS R6 P33 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P33 Log";
    begin
        Log.MarkField();
    end;
}
