// A dependency app whose Company Triggers subscriber writes a table: the install session of the app under test runs it
// (assumption install-company-triggers-all-apps), so a read of the table in the test session marks.
table 52960 "NF D Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52961 "NF D Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Row: Record "NF D Row";
    begin
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Note := 'from D';
            Row.Insert();
        end;
    end;
}

// The xRec of an Insert(true) on Item (a Microsoft table) in a table extension of a dependency app: the extension logs it
// into a SingleInstance codeunit (the shape of corpus "XB XSM Item Ext" logging into "XA XSM Log").
codeunit 52962 "NF D XLog"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Add(T: Text)
    begin
        Text += T + ';';
    end;

    procedure Get(): Text
    begin
        exit(Text);
    end;
}

tableextension 52963 "NF D Item Ext" extends Item
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('AI');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('AD');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "NF D XLog";
    begin
        Log.Add(Tag + ' x=' + Format(xRec."No.") + ' r=' + Format("No."));
    end;
}
