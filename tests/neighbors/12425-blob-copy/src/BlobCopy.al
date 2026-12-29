table 77240 "NBC Row"
{
    fields { field(1; Id; Integer) { } field(2; Qty; Integer) { } field(3; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.See(Content.HasValue(), Content.Length());
        Log.Write(Rec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.See(Content.HasValue(), Content.Length());
        Log.Write(Rec);
    end;
}

codeunit 77240 "NBC Log"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Clear()
    begin
        Seen := '';
    end;

    procedure See(HasValue: Boolean; Length: Integer)
    begin
        Seen += StrSubstNo('%1/%2;', HasValue, Length);
    end;

    procedure Get(): Text
    begin
        exit(Seen);
    end;

    procedure Write(var Row: Record "NBC Row")
    var
        O: OutStream;
    begin
        Row.Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
    end;
}

codeunit 77241 "NBC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "NBC Row";
        O: OutStream;
    begin
        Row.Id := 1;
        Row.Content.CreateOutStream(O);
        O.WriteText('installed');
        Row.Insert();
    end;
}

codeunit 77242 "NBC Tests"
{
    Subtype = Test;

    local procedure Stored(): Text
    var
        Row: Record "NBC Row";
        I: InStream;
        T: Text;
    begin
        Row.Get(1);
        Row.CalcFields(Content);
        Row.Content.CreateInStream(I);
        I.ReadText(T);
        exit(T);
    end;

    local procedure Report()
    var
        Log: Codeunit "NBC Log";
    begin
        Error('trigger saw %1 stored %2', Log.Get(), Stored());
    end;

    local procedure ModifyAllFails()
    var
        Row: Record "NBC Row";
    begin
        Row.ModifyAll(Qty, 1, true);
        Error('stop');
    end;

    local procedure DeleteAllFails()
    var
        Row: Record "NBC Row";
    begin
        Row.DeleteAll(true);
        Error('stop');
    end;

    [Test]
    procedure ModifyAllTriggerRolledBack()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.Clear();
        asserterror ModifyAllFails();
        Report();
    end;

    [Test]
    procedure DeleteAllTriggerRolledBack()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.Clear();
        asserterror DeleteAllFails();
        Report();
    end;

    [Test]
    procedure GetThenModifyRolledBack()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.Clear();
        asserterror GetModifyFails();
        Report();
    end;

    local procedure GetModifyFails()
    var
        Row: Record "NBC Row";
    begin
        Row.Get(1);
        Row.Qty := 1;
        Row.Modify(true);
        Error('stop');
    end;
}
