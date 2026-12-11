// The shapes the head refuses on purpose (al-vm pages/open_read_on.rs), in a codeunit of their own so that the refusals do not
// flag the tests of "NB5808 Tests".
codeunit 58091 "NB5808 Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB5808 Log";

    local procedure Stored(Groups: Integer)
    var
        Row: Record "NB5808 Row";
    begin
        Row.FillGroups(Groups);
        Log.Take();
    end;

    // After a read on that stopped after one block only Last and Close are measured: Next is refused on the head.
    [Test]
    procedure Flat60_NextAfterTheOpen()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        P.Next();
        P.Close();
    end;

    // The same for a SetValue.
    [Test]
    procedure Flat60_SetValueAfterTheOpen()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        P.CodeCtl.SetValue('X1');
        P.Close();
    end;

    // Last with the new-row line after a read on that stopped after one block: refused on the head.
    [Test]
    procedure Flat60_NewLine_Last()
    var
        P: TestPage "NB5808 Flat New Line";
    begin
        Stored(20);
        P.OpenEdit();
        P.Last();
        P.Close();
    end;

    // A view of exactly one window: the read on is not measured, refused on the head.
    [Test]
    procedure Flat20_Open()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Flat";
    begin
        Row.FillRows(20);
        P.OpenEdit();
        P.Close();
    end;
}
