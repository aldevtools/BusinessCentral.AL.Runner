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
