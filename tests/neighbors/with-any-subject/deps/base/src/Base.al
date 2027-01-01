codeunit 63260 "NB Sub"
{
    procedure Six(): Integer
    begin
        exit(6);
    end;
}

page 63261 "NB Page"
{
    PageType = Card;

    protected var
        BaseSub: Codeunit "NB Sub";
}
