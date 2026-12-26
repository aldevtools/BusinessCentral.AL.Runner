table 50115 "ANS SK Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Seq No."; Integer) { }
        field(4; Descr; Text[30]) { }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
        key(Seq; "Head Code", "Seq No.") { }
    }
}

page 50115 "ANS SK Part"
{
    PageType = ListPart;
    SourceTable = "ANS SK Line";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }
}

page 50116 "ANS SK Card"
{
    PageType = Card;
    SourceTable = "ANS Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "ANS SK Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.");
            }
        }
    }
}

/// <summary>The pinned scenario of a part read in another order, and the two ways next to it: `Next` onto a row, `Next` past the
/// last row (measured by the cells "ASN Numbering Other Order", not pinned), and an empty part.</summary>
codeunit 50115 "ANS Pinned Part"
{
    Subtype = Test;

    local procedure Seed(Numbers: List of [Integer])
    var
        Line: Record "ANS SK Line";
        Head: Record "ANS Head";
        Number: Integer;
        Seq: Integer;
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head.Id := 1;
        Head.Code := 'H1';
        Head.Insert();
        foreach Number in Numbers do begin
            Seq += 1;
            Line."Head Code" := 'H1';
            Line."Line No." := Number;
            Line."Seq No." := Seq;
            Line.Insert();
        end;
        Commit();
    end;

    local procedure Stored(Expected: Text)
    var
        Line: Record "ANS SK Line";
        Found: Text;
    begin
        if Line.FindSet() then
            repeat
                Found += Format(Line."Line No.", 0, 9) + Line.Descr + ' ';
            until Line.Next() = 0;
        if Found.TrimEnd() <> Expected then
            Error('Stored: %1, expected: %2', Found, Expected);
    end;

    [Test]
    procedure NextOntoRow_New()
    var
        P: TestPage "ANS SK Card";
        Numbers: List of [Integer];
    begin
        Numbers.Add(10000);
        Numbers.Add(20000);
        Seed(Numbers);
        P.OpenEdit();
        P.GoToKey(1);
        P.Lines.First();
        P.Lines.Next();
        P.Lines.New();
        P.Lines.Descr.SetValue('n');
        P.Close();
        Stored('10000 20000 30000n');
    end;

    [Test]
    procedure EmptyPart_New()
    var
        P: TestPage "ANS SK Card";
        Numbers: List of [Integer];
    begin
        Seed(Numbers);
        P.OpenEdit();
        P.GoToKey(1);
        P.Lines.New();
        P.Lines.Descr.SetValue('n');
        P.Close();
        Stored('20000n');
    end;

    [Test]
    procedure NextPastEnd_New()
    var
        P: TestPage "ANS SK Card";
        Numbers: List of [Integer];
    begin
        Numbers.Add(10000);
        Seed(Numbers);
        P.OpenEdit();
        P.GoToKey(1);
        P.Lines.First();
        P.Lines.Next();
        P.Lines.New();
        P.Lines.Descr.SetValue('n');
        P.Close();
        Stored('10000 30000n');
    end;
}
