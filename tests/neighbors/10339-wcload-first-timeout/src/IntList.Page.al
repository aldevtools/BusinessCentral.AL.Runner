page 88467 "NB RK Int List"
{
    PageType = List;
    SourceTable = "NB RK Int Row";
    Editable = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."Entry No.") { }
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
