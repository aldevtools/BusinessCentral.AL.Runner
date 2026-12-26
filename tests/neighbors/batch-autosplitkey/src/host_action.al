page 50118 "ASN Lm Action Card"
{
    PageType = Card;
    SourceTable = "ASN Lm Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            part(Lines; "ASN Lm Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadLine)
            {
                trigger OnAction()
                var
                    Row: Record "ASN Lm Row";
                begin
                    CurrPage.Lines.Page.GetRecord(Row);
                    if Row."Line No." <> 30 then
                        Error('Line %1', Row."Line No.");
                end;
            }
        }
    }
}

/// <summary>A host whose only code is an action: the landing of a move in the part (rows 10, 20, 30, a line typed with the key
/// 35 below 10, then Last) is read by the host's action, read over by a filter, or followed by a call on a host control.</summary>
codeunit 50119 "ANS Host Action"
{
    Subtype = Test;

    local procedure TypeAndLast(var P: TestPage "ASN Lm Action Card")
    var
        Row: Record "ASN Lm Row";
        Head: Record "ASN Lm Head";
        Number: Integer;
    begin
        Row.DeleteAll();
        foreach Number in NumbersToSeed() do begin
            Row."Head Code" := 'H1';
            Row."Line No." := Number;
            Row.Insert();
        end;
        Head.DeleteAll();
        Head.Id := 1;
        Head.Code := 'H1';
        Head.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey(1);
        P.Lines.First();
        P.Lines.New();
        P.Lines."Line No.".SetValue(35);
        P.Lines.Tag.SetValue('X');
        P.Lines.Last();
    end;

    local procedure NumbersToSeed() Numbers: List of [Integer]
    begin
        Numbers.Add(10);
        Numbers.Add(20);
        Numbers.Add(30);
    end;

    [Test]
    procedure HostActionReadsTheLanding()
    var
        P: TestPage "ASN Lm Action Card";
    begin
        TypeAndLast(P);
        P.ReadLine.Invoke();
    end;

    [Test]
    procedure HostActionNotCalled()
    var
        P: TestPage "ASN Lm Action Card";
    begin
        TypeAndLast(P);
        P.Lines.Filter.SetFilter(Tag, 'X');
    end;

    [Test]
    procedure HostControlCalled()
    var
        P: TestPage "ASN Lm Action Card";
    begin
        TypeAndLast(P);
        if P.Id.AsInteger() <> 1 then
            Error('Head %1', P.Id.Value);
        P.Lines.Filter.SetFilter(Tag, 'X');
    end;
}
