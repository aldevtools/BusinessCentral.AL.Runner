namespace ALLanguage.IsolationProbe;

// The pages of the cells of SdSaveValuesFailed.Codeunit.al (AL Runner PR 10477 fix round 2).
page 55850 "LT SD SV Failed Card"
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

page 55851 "LT SD SV Failed Modal"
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

page 55852 "LT SD SV Failed Card Req"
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
