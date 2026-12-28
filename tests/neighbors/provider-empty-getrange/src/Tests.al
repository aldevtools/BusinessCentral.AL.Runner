// Every test ends in Error(log): a test differs exactly when the log or the refusal differs.
codeunit 78640 "NPR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NPR Log";

    local procedure Seed()
    var
        Header: Record "NPR Header";
        Line: Record "NPR Line";
        Detail: Record "NPR Detail";
    begin
        Header.DeleteAll();
        Line.DeleteAll();
        Detail.DeleteAll();
        Header."No." := 'H1';
        Header.Insert();
        Header."No." := 'H2';
        Header.Insert();
        Line."Header No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        Detail."Header No." := 'H1';
        Detail."Line No." := 10000;
        Detail.Seq := 1;
        Detail.Insert();
        Log.Reset();
    end;

    local procedure Header(No: Code[20]) Result: Record "NPR Header"
    begin
        Result.Get(No);
    end;

    [Test]
    procedure ReadsFilter_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Reads";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure ReadsFilter_FirstAfterEmpty()
    var
        Host: TestPage "NPR Card Reads";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure ReadsFilter_FirstNeverEmpty()
    var
        Host: TestPage "NPR Card Reads";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure Blind_FirstAfterEmpty()
    var
        Host: TestPage "NPR Card Blind";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure Blind_FirstWhileEmpty()
    var
        Host: TestPage "NPR Card Blind";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure NoTriggers_FirstAfterEmpty()
    var
        Host: TestPage "NPR Card None";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Log.Step('seq=' + Host.Det.Seq.Value());
        Error(Log.Dump());
    end;

    [Test]
    procedure PartWithAction_Empty()
    var
        Host: TestPage "NPR Card Action";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure PartWithFieldTrigger_Empty()
    var
        Host: TestPage "NPR Card Field Trigger";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure EditableListPart_Empty()
    var
        Host: TestPage "NPR Card Editable";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure TwoAllowedOnly_Empty()
    var
        Host: TestPage "NPR Card Two Allowed";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure ListPlusHost_Empty()
    var
        Host: TestPage "NPR ListPlus Host";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure ExtensionPart_Empty()
    var
        Host: TestPage "NPR Card Extended";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;
}
