page 88466 "NB RK Dec List"
{
    PageType = List;
    SourceTable = "NB RK Dec Row";
    Editable = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec.Value) { }
                field(Shown; ShownVar) { }
                field(AmountCtl; Rec.Amount) { Editable = AmountEditable; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ShownVar := Rec.Amount * 10;
        AmountEditable := Rec.Amount mod 2 = 0;
    end;

    var
        ShownVar: Integer;
        AmountEditable: Boolean;
}
