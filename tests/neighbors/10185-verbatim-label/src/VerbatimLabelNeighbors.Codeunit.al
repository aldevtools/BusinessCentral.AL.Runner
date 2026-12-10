// Neighbors of issue 10185: the other forms of a Label or TextConst text, and the forms that kept main's reading.
codeunit 50111 "Verbatim Label Neighbors"
{
    Subtype = Test;

    var
        NoPropsLbl: Label @'abc';
        CommentLbl: Label @'abc', Comment = 'a note';
        EmptyLbl: Label @'';
        QuoteLbl: Label @'it''s', Locked = true;
        LfLbl: Label @'a
b', Locked = true;
        MaxLbl: Label @'abc', MaxLength = 2;
        AllPropsLbl: Label @'abc', Comment = 'x', MaxLength = 2, Locked = true;
        PlainLbl: Label 'abc', Locked = true;
        PlainQuoteLbl: Label 'it''s', Locked = true;
        VerbatimTc: TextConst ENU = @'abc';
        PlainTc: TextConst ENU = 'abc';

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but got [%2] (%3 characters)', Want, Got, StrLen(Got));
    end;

    [Test]
    procedure GlobalNoProperties()
    begin
        Check(NoPropsLbl, 'abc');
    end;

    [Test]
    procedure GlobalComment()
    begin
        Check(CommentLbl, 'abc');
    end;

    [Test]
    procedure LocalLocked()
    var
        LocalLbl: Label @'abc', Locked = true;
    begin
        Check(LocalLbl, 'abc');
    end;

    [Test]
    procedure Empty()
    begin
        Check(EmptyLbl, '');
    end;

    [Test]
    procedure DoubledQuote()
    begin
        Check(QuoteLbl, 'it''s');
    end;

    [Test]
    procedure LfLineEnd()
    var
        Lf: Text[1];
    begin
        Lf[1] := 10;
        Check(LfLbl, 'a' + Lf + 'b');
    end;

    [Test]
    procedure MaxLengthCuts()
    begin
        Check(MaxLbl, 'ab');
    end;

    [Test]
    procedure AllProperties()
    begin
        Check(AllPropsLbl, 'ab');
    end;

    [Test]
    procedure StrSubstNoOfVerbatimLabel()
    begin
        Check(StrSubstNo(QuoteLbl), 'it''s');
    end;

    [Test]
    procedure VerbatimTextConst()
    begin
        Check(VerbatimTc, 'abc');
    end;

    [Test]
    procedure PlainLabelKeepsMain()
    begin
        Check(PlainLbl, 'abc');
    end;

    [Test]
    procedure PlainDoubledQuoteKeepsMain()
    begin
        Check(PlainQuoteLbl, 'it''s');
    end;

    [Test]
    procedure PlainTextConstKeepsMain()
    begin
        Check(PlainTc, 'abc');
    end;

    [Test]
    procedure VerbatimExpressionKeepsMain()
    begin
        Check(@'it''s', 'it''s');
    end;
}
