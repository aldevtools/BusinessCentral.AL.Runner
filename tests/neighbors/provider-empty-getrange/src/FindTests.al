codeunit 78641 "NPR Find Tests"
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
    procedure FindReads_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Find Reads";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure FindReads_FirstAfterEmpty()
    var
        Host: TestPage "NPR Card Find Reads";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure FindBlind_FirstAfterEmpty()
    var
        Host: TestPage "NPR Card Find Blind";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;

    [Test]
    procedure FindBlind_FirstNeverEmpty()
    var
        Host: TestPage "NPR Card Find Blind";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H1'));
        Log.Step('first=' + Format(Host.Det.First()));
        Error(Log.Dump());
    end;
}
