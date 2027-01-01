// A search of a codeunit in a List of codeunits (also under a used TryFunction), and a used TryFunction of a table extension.
table 77320 "NB TA Ext Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 77320 "NB TA Ext Row Ext" extends "NB TA Ext Row"
{
    [TryFunction]
    procedure TryTake(Side: Interface "TAE Side"; var Ran: Boolean)
    begin
        Ran := true;
    end;
}

codeunit 77320 "NB TA Search Tests"
{
    Subtype = Test;

    var
        Items: List of [Codeunit "TAE Worker"];
        Item: Codeunit "TAE Worker";
        Ran: Boolean;

    [Test]
    procedure Codeunits_Contains_Argument()
    var
        Ok: Boolean;
    begin
        Ok := TryValue(Items.Contains(Item));
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_IndexOf_Argument()
    var
        Ok: Boolean;
    begin
        Items.Add(Item);
        Ok := TryValue(Items.IndexOf(Item));
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_LastIndexOf_Argument()
    var
        Ok: Boolean;
    begin
        Ok := TryValue(Items.LastIndexOf(Item));
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_Remove_Argument()
    var
        Ok: Boolean;
    begin
        Items.Add(Item);
        Ok := TryValue(Items.Remove(Item));
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_Remove_Statement()
    begin
        asserterror Items.Remove(Item);
        if StrPos(GetLastErrorText(), 'NavCodeunitHandle') = 0 then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Codeunits_Body()
    var
        Ok: Boolean;
    begin
        Ok := TrySearch(false);
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_BodyStatement()
    var
        Ok: Boolean;
    begin
        Items.Add(Item);
        Ok := TrySearch(true);
        Check(Ok);
    end;

    [Test]
    procedure Codeunits_BodyDropped()
    begin
        asserterror TrySearch(false);
        if StrPos(GetLastErrorText(), 'NavCodeunitHandle') = 0 then
            Error('%1', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TrySearch(Statement: Boolean)
    var
        Found: Integer;
    begin
        if Statement then
            Items.Remove(Item)
        else
            Found := Items.IndexOf(Item);
        Ran := true;
    end;

    [Test]
    procedure TableExtension_Unset()
    var
        Row: Record "NB TA Ext Row";
        Side: Interface "TAE Side";
        Ok: Boolean;
    begin
        Ok := Row.TryTake(Side, Ran);
        if Ok or Ran then
            Error('%1|%2', Ok, Ran);
    end;

    [TryFunction]
    local procedure TryValue(Value: Variant)
    begin
        Ran := true;
    end;

    local procedure Check(Ok: Boolean)
    begin
        if Ok or Ran or (StrPos(GetLastErrorText(), 'NavCodeunitHandle') = 0) then
            Error('%1|%2|%3', Ok, Ran, GetLastErrorText());
    end;
}
