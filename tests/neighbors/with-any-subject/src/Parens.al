// Parentheses around a subject change nothing (BC 28.5 standalone cells R01 to R21, assumption with-any-subject).
codeunit 63228 "NW Paren"
{
    procedure Four(): Integer
    begin
        exit(4);
    end;

    procedure ThisOnce() R: Integer
    begin
        with (this) do
            R := Four();
    end;

    procedure ThisTwice() R: Integer
    begin
        with ((this)) do
            R := Four();
    end;
}

page 63229 "NW Paren Page"
{
    PageType = Card;

    protected var
        Held: Codeunit "NW Paren";

    procedure Five(): Integer
    begin
        exit(5);
    end;

    procedure ViaThis() R: Integer
    begin
        with (this) do
            R := Five();
    end;

    procedure ViaCurrPage() R: Integer
    begin
        with (CurrPage.Held) do
            R := Four();
    end;

    // Same name as the member of the subject, so that main compiles the app.
    local procedure Four(): Integer
    begin
        exit(40);
    end;
}

codeunit 63235 "NW Paren Tests"
{
    Subtype = Test;

    var
        Count: Integer;

    local procedure Want(Got: Integer; Expected: Integer)
    begin
        if Got <> Expected then
            Error('got %1, want %2', Got, Expected);
    end;

    // Same name as the member of the list, so that main compiles the app.
    local procedure Add(Value: Text)
    begin
    end;

    local procedure Make(): Codeunit "NW Paren"
    var
        C: Codeunit "NW Paren";
    begin
        exit(C);
    end;

    [Test]
    procedure CodeunitInParentheses()
    var
        C: Codeunit "NW Paren";
    begin
        with (C) do
            Want(Four(), 4);
    end;

    [Test]
    procedure CodeunitInTwoParentheses()
    var
        C: Codeunit "NW Paren";
    begin
        with ((C)) do
            Want(Four(), 4);
    end;

    [Test]
    procedure FunctionResultInParentheses()
    begin
        with (Make()) do
            Want(Four(), 4);
    end;

    [Test]
    procedure ListInParentheses()
    var
        L: List of [Text];
    begin
        Count := 99;
        with (L) do begin
            Add('a');
            Want(Count, 1);
        end;
    end;

    [Test]
    procedure PageInParentheses()
    var
        P: Page "NW Paren Page";
    begin
        with (P) do
            Want(Five(), 5);
    end;

    [Test]
    procedure ThisInParentheses()
    var
        C: Codeunit "NW Paren";
    begin
        Want(C.ThisOnce(), 4);
        Want(C.ThisTwice(), 4);
    end;

    [Test]
    procedure ThisAndCurrPageOfAPageInParentheses()
    var
        P: Page "NW Paren Page";
    begin
        Want(P.ViaThis(), 5);
        Want(P.ViaCurrPage(), 4);
    end;

    [Test]
    procedure TypeNameInParentheses()
    begin
        with (Session) do
            if ApplicationArea() <> '' then
                Error('got %1', ApplicationArea());
    end;
}
