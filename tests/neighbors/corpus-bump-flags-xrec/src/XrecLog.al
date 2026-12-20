// The xRec of an Insert(true) on Item that a dependency's table extension writes into a SingleInstance codeunit
// (corpus "XA XSM Log", "XB XSM Item Ext"). The test is flagged only where it reads what the log holds.
codeunit 52987 "NF Xrec Log Tests"
{
    Subtype = Test;

    [Test]
    procedure Xrec_LogNeverRead()
    var
        Item: Record Item;
    begin
        Item."No." := 'NFX-1';
        Item.Insert(true);
        if not Item.Get('NFX-1') then
            Error('inserted row missing');
    end;

    [Test]
    procedure Xrec_LogRead()
    var
        Item: Record Item;
        Log: Codeunit "NF D XLog";
    begin
        Item."No." := 'NFX-2';
        Item.Insert(true);
        if StrLen(Log.Get()) = 0 then
            Error('no log');
    end;

    [Test]
    procedure Xrec_DeleteLogNeverRead()
    var
        Item: Record Item;
    begin
        Item."No." := 'NFX-3';
        Item.Insert(false);
        Item.Delete(true);
    end;
}
