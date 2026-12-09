namespace ALLanguage.IsolationProbe;

// Two SaveValues pages for the test isolation probes "LT SD SaveValues Required Function" (55819),
// "LT SD SaveValues Test Page" (55820) and "LT SD SaveValues Modal" (55821). Each page counts the
// OnValidate calls of its text field, so a restored value is told from a fresh one by the counter.
page 61321 "LT SD SaveValues Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 61322 "LT SD SaveValues Dialog"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}
