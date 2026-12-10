page 88464 "NB RK Code List"
{
    PageType = List;
    SourceTable = "NB RK Code Row";
    Editable = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."No.") { }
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
